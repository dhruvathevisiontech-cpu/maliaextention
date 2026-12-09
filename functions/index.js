const { setGlobalOptions } = require("firebase-functions");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");
const crypto = require("crypto");
const { Country, State } = require("country-state-city");
admin.initializeApp();
setGlobalOptions({ maxInstances: 10 });
const GMAIL_EMAIL = defineSecret("GMAIL_EMAIL");
const GMAIL_PASSWORD = defineSecret("GMAIL_PASSWORD");
const SHOPIFY_CLIENT_ID = defineSecret("SHOPIFY_CLIENT_ID");
const SHOPIFY_CLIENT_SECRET = defineSecret("SHOPIFY_CLIENT_SECRET");
const OTP_HASH_SECRET = defineSecret("OTP_HASH_SECRET");
const SHOPIFY_STORE_DOMAIN = "7b4ae8-00.myshopify.com";
const SHOPIFY_API_VERSION = "2026-10";
const SHOPIFY_TOKEN_URL =`https://${SHOPIFY_STORE_DOMAIN}/admin/oauth/access_token`;
const SHOPIFY_GRAPHQL_URL =`https://${SHOPIFY_STORE_DOMAIN}/admin/api/${SHOPIFY_API_VERSION}/graphql.json`;
const kajabiFunctions = require("./kajabiFunctions");
const cloudinaryFunctions = require("./cloudinaryFunctions");
const {
  getCloudinarySecrets,
  uploadProfileImage,
  deleteProfileImage,
} = require("./cloudinaryService");
exports.getTestLessonVideoUrl = cloudinaryFunctions.getTestLessonVideoUrl;
exports.testKajabiConnection = kajabiFunctions.testKajabiConnection;
exports.getKajabiCourses = kajabiFunctions.getKajabiCourses;
exports.getKajabiCourseDetails =kajabiFunctions.getKajabiCourseDetails;
exports.checkKajabiCourseAccess = kajabiFunctions.checkKajabiCourseAccess;
let cachedShopifyToken = null;
let shopifyTokenExpiry = 0;
let tokenRequestInProgress = null;
function normalizeEmail(email) {return String(email || "").trim().toLowerCase();}
function isValidEmail(email) {return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);}
async function getShopifyAdminToken() {
  if (
    cachedShopifyToken &&
    Date.now() < shopifyTokenExpiry - 5 * 60 * 1000
  ) {
    return cachedShopifyToken;
  }
  if (tokenRequestInProgress) {
    return tokenRequestInProgress;
  }
  tokenRequestInProgress = (async () => {
    const clientId = SHOPIFY_CLIENT_ID.value();
    const clientSecret = SHOPIFY_CLIENT_SECRET.value();
    if (!clientId || !clientSecret) {
      throw new Error(
        "Shopify Client ID or Client Secret is missing."
      );
    }
    const body = new URLSearchParams({
      grant_type: "client_credentials",
      client_id: clientId,
      client_secret: clientSecret,
    });
    const response = await fetch(SHOPIFY_TOKEN_URL, {
      method: "POST",
      headers: {
        "Content-Type": "application/x-www-form-urlencoded",
        "Accept": "application/json",
      },
      body,
      signal: AbortSignal.timeout(15000),
    });
    const responseText = await response.text();
    let responseData;
    try {
      responseData = JSON.parse(responseText);
    } catch (error) {
      throw new Error(
        "Shopify token endpoint returned an invalid response."
      );
    }
    if (!response.ok || !responseData.access_token) {
      throw new Error(
        "Unable to authenticate with Shopify Admin API."
      );
    }
    cachedShopifyToken = responseData.access_token;
    const expiresIn = Number(responseData.expires_in || 86399);
    shopifyTokenExpiry = Date.now() + expiresIn * 1000;
    return cachedShopifyToken;
  })();
  try {
    return await tokenRequestInProgress;
  } finally {
    tokenRequestInProgress = null;
  }
}
async function findShopifyCustomerByEmail(email) {
  const normalizedEmail = normalizeEmail(email);
  const accessToken = await getShopifyAdminToken();
  const escapedEmail = normalizedEmail
    .replace(/\\/g, "\\\\")
    .replace(/"/g, '\\"');
  const customerQuery = `email:"${escapedEmail}"`;
  const graphqlQuery = `
    query FindCustomerByEmail($query: String!) {
      customers(first: 10, query: $query) {
        nodes {
          id
          email
          firstName
          lastName
        }
      }
    }
  `;
  const response = await fetch(SHOPIFY_GRAPHQL_URL, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Accept": "application/json",
      "X-Shopify-Access-Token": accessToken,
    },
    body: JSON.stringify({
      query: graphqlQuery,
      variables: {
        query: customerQuery,
      },
    }),
    signal: AbortSignal.timeout(15000),
  });
  const responseText = await response.text();
  let data;
  try {
    data = JSON.parse(responseText);
  } catch (error) {
    throw new Error(
      "Shopify customer API returned an invalid response."
    );
  }
  if (!response.ok) {
    throw new Error(
      "Shopify customer lookup failed."
    );
  }
  if (data.errors) {
    throw new Error(
      "Shopify customer GraphQL query failed."
    );
  }
  const customers = data.data?.customers?.nodes || [];
  const customer = customers.find(
    (item) =>
      normalizeEmail(item.email) === normalizedEmail
  );
  if (!customer) {
    return null;
  }
  return customer;
}

// Send a GraphQL request to Shopify Admin API.
async function callShopifyGraphQL(query, variables = {}) {
  const accessToken = await getShopifyAdminToken();

  const response = await fetch(SHOPIFY_GRAPHQL_URL, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Accept": "application/json",
      "X-Shopify-Access-Token": accessToken,
    },
    body: JSON.stringify({ query, variables }),
    signal: AbortSignal.timeout(15000),
  });

  const responseText = await response.text();

  let responseData;

  try {
    responseData = JSON.parse(responseText);
  } catch (error) {
    throw new Error("Shopify returned an invalid GraphQL response.");
  }

  if (!response.ok || responseData.errors?.length) {
    console.error("SHOPIFY GRAPHQL ERROR:", {
      status: response.status,
      errors: responseData.errors || [],
    });

    throw new Error("Shopify profile request failed.");
  }

  return responseData.data;
}

async function uploadImageToShopify({
  uid,
  base64Data,
  mimeType,
}) {
  const extensions = {
    "image/jpeg": "jpg",
    "image/png": "png",
    "image/webp": "webp",
  };

  const extension = extensions[mimeType];

  if (!extension) {
    throw new HttpsError(
      "invalid-argument",
      "Only JPEG, PNG, and WebP images are supported."
    );
  }

  const buffer = Buffer.from(base64Data, "base64");

  if (!buffer.length || buffer.length > 4 * 1024 * 1024) {
    throw new HttpsError(
      "invalid-argument",
      "Profile image must be smaller than 4 MB."
    );
  }

  const filename = `customer-${uid}-profile.${extension}`;

  // Step 1: Ask Shopify for a staged upload target.
  const stagedData = await callShopifyGraphQL(
    `
      mutation CreateProfileImageUpload(
        $input: [StagedUploadInput!]!
      ) {
        stagedUploadsCreate(input: $input) {
          stagedTargets {
            url
            resourceUrl
            parameters {
              name
              value
            }
          }
          userErrors {
            field
            message
          }
        }
      }
    `,
    {
      input: [{
        filename,
        mimeType,
        httpMethod: "POST",
        resource: "IMAGE",
      }],
    }
  );

  const staged = stagedData?.stagedUploadsCreate;

  if (staged?.userErrors?.length || !staged?.stagedTargets?.length) {
    throw new Error(
      staged?.userErrors?.map(e => e.message).join(", ") ||
      "Shopify could not prepare the image upload."
    );
  }

  const target = staged.stagedTargets[0];

  // Step 2: Upload the image to Shopify's temporary upload URL.
  const form = new FormData();

  for (const parameter of target.parameters) {
    form.append(parameter.name, parameter.value);
  }

  form.append(
    "file",
    new Blob([buffer], { type: mimeType }),
    filename
  );

  const uploadResponse = await fetch(target.url, {
    method: "POST",
    body: form,
  });

  if (!uploadResponse.ok) {
    throw new Error(
      `Shopify image upload failed: ${uploadResponse.status}`
    );
  }

  // Step 3: Create a permanent Shopify Files asset.
  const fileData = await callShopifyGraphQL(
    `
      mutation CreateProfileFile($files: [FileCreateInput!]!) {
        fileCreate(files: $files) {
          files {
            id
            fileStatus
          }
          userErrors {
            field
            message
          }
        }
      }
    `,
    {
      files: [{
        alt: `Customer profile photo ${uid}`,
        contentType: "IMAGE",
        originalSource: target.resourceUrl,
      }],
    }
  );

  const fileResult = fileData?.fileCreate;

  if (fileResult?.userErrors?.length || !fileResult?.files?.length) {
    throw new Error(
      fileResult?.userErrors?.map(e => e.message).join(", ") ||
      "Shopify could not create the profile image."
    );
  }

  return fileResult.files[0].id;
}

async function saveCustomerProfileMetaobject({
  uid,
  customerId,
  imageFileId,
}) {
  const handle = `customer-${uid}`;

  const metaobjectData = await callShopifyGraphQL(
    `
      mutation SaveCustomerProfile(
        $handle: MetaobjectHandleInput!,
        $metaobject: MetaobjectUpsertInput!
      ) {
        metaobjectUpsert(
          handle: $handle,
          metaobject: $metaobject
        ) {
          metaobject {
            id
            handle
          }
          userErrors {
            field
            message
          }
        }
      }
    `,
    {
      handle: {
        type: "customer_profile",
        handle,
      },
      metaobject: {
        fields: [
          {
            key: "customer_id",
            value: customerId,
          },
          {
            key: "profile_image",
            value: imageFileId,
          },
        ],
      },
    }
  );

  const result = metaobjectData?.metaobjectUpsert;

  if (result?.userErrors?.length || !result?.metaobject?.id) {
    throw new Error(
      result?.userErrors?.map(e => e.message).join(", ") ||
      "Could not save customer profile Metaobject."
    );
  }

  const metaobjectId = result.metaobject.id;

  // Link the Metaobject to the Shopify customer.
  const linkData = await callShopifyGraphQL(
    `
      mutation LinkCustomerProfile(
        $metafields: [MetafieldsSetInput!]!
      ) {
        metafieldsSet(metafields: $metafields) {
          metafields {
            id
            namespace
            key
          }
          userErrors {
            field
            message
          }
        }
      }
    `,
    {
      metafields: [{
        ownerId: customerId,
        namespace: "custom",
        key: "customer_profile",
        type: "metaobject_reference",
        value: metaobjectId,
      }],
    }
  );

  const linkResult = linkData?.metafieldsSet;

  if (linkResult?.userErrors?.length) {
    throw new Error(
      linkResult.userErrors.map(e => e.message).join(", ")
    );
  }

  return metaobjectId;
}


// Upload a profile photo to Cloudinary and save its URL
// to the authenticated Shopify customer's custom.profile_image1 metafield.
exports.uploadProfilePhoto = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
      ...getCloudinarySecrets(),
    ],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to upload a profile photo."
        );
      }

      const uid = request.auth.uid;
      const mimeType = String(request.data?.mimeType || "");
      const base64Data = String(request.data?.base64Data || "");

      if (!["image/jpeg", "image/png", "image/webp"].includes(mimeType)) {
        throw new HttpsError(
          "invalid-argument",
          "Only JPEG, PNG, and WebP images are supported."
        );
      }

      if (
        !base64Data ||
        !/^[A-Za-z0-9+/]+={0,2}$/.test(base64Data)
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Invalid image data."
        );
      }

      const imageBuffer = Buffer.from(base64Data, "base64");

      if (
        imageBuffer.length === 0 ||
        imageBuffer.length > 4 * 1024 * 1024
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Profile photo must be smaller than 4 MB."
        );
      }

      const isJpeg =
        mimeType === "image/jpeg" &&
        imageBuffer[0] === 0xff &&
        imageBuffer[1] === 0xd8 &&
        imageBuffer[2] === 0xff;

      const isPng =
        mimeType === "image/png" &&
        imageBuffer.subarray(0, 8).equals(
          Buffer.from([137, 80, 78, 71, 13, 10, 26, 10])
        );

      const isWebp =
        mimeType === "image/webp" &&
        imageBuffer.toString("ascii", 0, 4) === "RIFF" &&
        imageBuffer.toString("ascii", 8, 12) === "WEBP";

      if (!isJpeg && !isPng && !isWebp) {
        throw new HttpsError(
          "invalid-argument",
          "The uploaded file is not a valid supported image."
        );
      }

      // Resolve the Shopify customer using the authenticated
      // Firebase user's email. Never trust a customer ID from Flutter.
      const customer = await getAuthenticatedShopifyCustomer(uid);

      // Upload to Cloudinary using the existing Malia service.
      const uploaded = await uploadProfileImage(
        uid,
        mimeType,
        base64Data
      );

      if (!uploaded?.secureUrl) {
        throw new Error("Cloudinary did not return an image URL.");
      }

      // Save the Cloudinary URL to the Shopify customer metafield.
      const result = await callShopifyGraphQL(
        `
          mutation SaveCustomerProfileImage(
            $metafields: [MetafieldsSetInput!]!
          ) {
            metafieldsSet(metafields: $metafields) {
              metafields {
                id
                namespace
                key
                value
              }
              userErrors {
                field
                message
              }
            }
          }
        `,
        {
          metafields: [
            {
              ownerId: customer.id,
              namespace: "custom",
              key: "profile_image1",
              type: "url",
              value: uploaded.secureUrl,
            },
          ],
        }
      );
            const saveResult = result?.metafieldsSet;

            if (
              saveResult?.userErrors?.length ||
              !saveResult?.metafields?.length
            ) {
              try {
                await deleteProfileImage(uid);
              } catch (cleanupError) {
                console.warn(
                  "CLOUDINARY UPLOAD ROLLBACK WARNING:",
                  cleanupError
                );
              }

              if (saveResult?.userErrors?.length) {
                throw new HttpsError(
                  "failed-precondition",
                  saveResult.userErrors
                    .map((item) => item.message)
                    .join(", ")
                );
              }

              throw new Error(
                "Shopify did not save the profile image metafield."
              );
            }

      return {
        success: true,
        profilePhotoUrl: uploaded.secureUrl,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("PROFILE PHOTO UPLOAD ERROR:", error);

      throw new HttpsError(
        "internal",
        "Unable to upload your profile photo. Please try again."
      );
    }
  }
);


// Remove the profile image URL from the Shopify customer metafield.
exports.deleteProfilePhoto = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
      ...getCloudinarySecrets(),
    ],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to remove your profile photo."
        );
      }

      const customer = await getAuthenticatedShopifyCustomer(
        request.auth.uid
      );

      const result = await callShopifyGraphQL(
        `
          mutation DeleteCustomerProfileImage(
            $metafields: [MetafieldIdentifierInput!]!
          ) {
            metafieldsDelete(metafields: $metafields) {
              deletedMetafields {
                namespace
                key
                ownerId
              }
              userErrors {
                field
                message
              }
            }
          }
        `,
        {
          metafields: [
            {
              ownerId: customer.id,
              namespace: "custom",
              key: "profile_image1",
            },
          ],
        }
      );

      const deleteResult = result?.metafieldsDelete;

      if (deleteResult?.userErrors?.length) {
        throw new HttpsError(
          "failed-precondition",
          deleteResult.userErrors.map((item) => item.message).join(", ")
        );
      }

      try {
        await deleteProfileImage(request.auth.uid);
      } catch (cloudinaryError) {
         console.warn(
           "CLOUDINARY PROFILE PHOTO CLEANUP WARNING:",
           cloudinaryError
         );
      }
      return { success: true };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("PROFILE PHOTO DELETE ERROR:", error);

      throw new HttpsError(
        "internal",
        "Unable to remove your profile photo. Please try again."
      );
    }
  }
);


// Get the authenticated user's Shopify customer.

// Get the authenticated user's Shopify customer.
// Cache the Shopify customer ID on the server to avoid
// searching Shopify by email on every profile request.
async function getAuthenticatedShopifyCustomer(uid) {
  const linkRef = admin.firestore()
    .collection("shopifyCustomerLinks")
    .doc(uid);

  // First check the server-side customer ID cache.
  const linkSnapshot = await linkRef.get();

  if (linkSnapshot.exists) {
    const cachedCustomerId = linkSnapshot.data()?.customerId;

    if (cachedCustomerId) {
      return { id: cachedCustomerId };
    }
  }

  // First-time lookup: resolve the Firebase user's email.
  const firebaseUser = await admin.auth().getUser(uid);
  const email = normalizeEmail(firebaseUser.email);

  if (!isValidEmail(email)) {
    throw new HttpsError(
      "failed-precondition",
      "Your account does not have a valid email address."
    );
  }

  const customer = await findShopifyCustomerByEmail(email);

  if (!customer) {
    throw new HttpsError(
      "not-found",
      "No Shopify customer account was found for your email address."
    );
  }

  // Save the verified Shopify customer ID server-side.
  await linkRef.set({
    customerId: customer.id,
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  return customer;
}


// Retrieve the signed-in user's profile.
exports.getCustomerProfile = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
    ],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to view your profile."
        );
      }

      const customer = await getAuthenticatedShopifyCustomer(
        request.auth.uid
      );

      const data = await callShopifyGraphQL(
        `
          query GetMaliaCustomerProfile($id: ID!) {
            customer(id: $id) {
              id
              firstName
              lastName
              defaultEmailAddress {
                emailAddress
              }
              defaultPhoneNumber {
                phoneNumber
              }
            }
          }
        `,
        { id: customer.id }
      );

      const shopifyCustomer = data?.customer;

      if (!shopifyCustomer) {
        throw new HttpsError(
          "not-found",
          "Your Shopify customer profile could not be found."
        );
      }

      const profileDoc = await admin.firestore()
        .collection("users")
        .doc(request.auth.uid)
        .collection("profile")
        .doc("details")
        .get();

      const profileData = profileDoc.exists
        ? profileDoc.data()
        : {};


      const profileImageData = await callShopifyGraphQL(
        `
          query GetCustomerProfileImage($id: ID!) {
            customer(id: $id) {
              metafield(
                namespace: "custom",
                key: "profile_image1"
              ) {
                value
              }
            }
          }
        `,
        { id: customer.id }
      );

      const profileImageUrl =
        profileImageData?.customer?.metafield?.value || "";

      console.log("PROFILE IMAGE METAFIELD RESULT:", {
        customerId: customer.id,
        profileImageUrl,
      });



      return {
        success: true,
        customer: {
          id: shopifyCustomer.id,
          firstName: shopifyCustomer.firstName || "",
          lastName: shopifyCustomer.lastName || "",
          email:
            shopifyCustomer.defaultEmailAddress?.emailAddress || "",
          phone:
            shopifyCustomer.defaultPhoneNumber?.phoneNumber || "",
        },
        profile: {
          dateOfBirth: profileData.dateOfBirth || "",
          profilePhotoUrl: profileImageUrl,
        },
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("GET CUSTOMER PROFILE ERROR:", error);

      throw new HttpsError(
        "internal",
        "Unable to load your profile. Please try again."
      );
    }
  }
);

// Update Shopify customer details and Firestore profile details.
exports.updateCustomerProfile = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
    ],
  },
  async (request) => {
    try {
      const startedAt = Date.now();

      console.info("[PROFILE UPDATE] Started");
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to update your profile."
        );
      }

      const firstName = String(
        request.data?.firstName || ""
      ).trim();

      const lastName = String(
        request.data?.lastName || ""
      ).trim();

      const phone = String(
        request.data?.phone || ""
      ).trim();

      const dateOfBirth = String(
        request.data?.dateOfBirth || ""
      ).trim();

      if (firstName.length < 2 || lastName.length < 2) {
        throw new HttpsError(
          "invalid-argument",
          "Please enter a valid first and last name."
        );
      }

      if (!/^\+[1-9]\d{7,14}$/.test(phone)) {
        throw new HttpsError(
          "invalid-argument",
          "Please enter a valid international phone number."
        );
      }

      if (dateOfBirth) {
        const validDateFormat = /^\d{4}-\d{2}-\d{2}$/.test(dateOfBirth);
        const parsedDate = validDateFormat
          ? new Date(`${dateOfBirth}T00:00:00.000Z`)
          : null;

        if (
          !parsedDate ||
          Number.isNaN(parsedDate.getTime()) ||
          parsedDate.toISOString().slice(0, 10) !== dateOfBirth ||
          parsedDate.getTime() > Date.now()
        ) {
          throw new HttpsError(
            "invalid-argument",
            "Please provide a valid date of birth."
          );
        }
      }
      const lookupStartedAt = Date.now();

      const customer = await getAuthenticatedShopifyCustomer(
        request.auth.uid
      );
      console.info(
        "[PROFILE UPDATE] Customer lookup:",
        Date.now() - lookupStartedAt,
        "ms"
      );
      const shopifyStartedAt = Date.now();

      const data = await callShopifyGraphQL(
        `
          mutation UpdateMaliaCustomerProfile($input: CustomerInput!) {
            customerUpdate(input: $input) {
              customer {
                id
                firstName
                lastName
                defaultEmailAddress {
                  emailAddress
                }
                defaultPhoneNumber {
                  phoneNumber
                }
              }
              userErrors {
                field
                message
              }
            }
          }
        `,
        {
          input: {
            id: customer.id,
            firstName,
            lastName,
            phone,
          },
        }
      );
      console.info(
        "[PROFILE UPDATE] Shopify mutation:",
        Date.now() - shopifyStartedAt,
        "ms"
      );

      const result = data?.customerUpdate;

      if (result?.userErrors?.length) {
        const messages = result.userErrors
          .map((item) => item.message)
          .join(", ");

        throw new HttpsError(
          "failed-precondition",
          messages || "Shopify could not update your profile."
        );
      }

      if (!result?.customer) {
        throw new Error("Shopify did not return the updated customer.");
      }

      const profileRef = admin.firestore()
        .collection("users")
        .doc(request.auth.uid)
        .collection("profile")
        .doc("details");

      const profileUpdate = {
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      if (dateOfBirth) {
        profileUpdate.dateOfBirth = dateOfBirth;
      } else {
        profileUpdate.dateOfBirth =
          admin.firestore.FieldValue.delete();
      }
      const firestoreStartedAt = Date.now();

      await profileRef.set(profileUpdate, { merge: true });

      console.info(
        "[PROFILE UPDATE] Firestore save:",
        Date.now() - firestoreStartedAt,
        "ms"
      );

      console.info(
        "[PROFILE UPDATE] Total duration:",
        Date.now() - startedAt,
        "ms"
      );

      return {
        success: true,
        customer: {
          id: result.customer.id,
          firstName: result.customer.firstName || "",
          lastName: result.customer.lastName || "",
          email:
            result.customer.defaultEmailAddress?.emailAddress || "",
          phone:
            result.customer.defaultPhoneNumber?.phoneNumber || "",
        },
        dateOfBirth,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("UPDATE CUSTOMER PROFILE ERROR:", error);

      throw new HttpsError(
        "internal",
        "Unable to update your profile. Please try again."
      );
    }
  }
);

exports.checkShopifyCustomerByEmail = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
    ],
  },
  async (request) => {
    try {
      const email = normalizeEmail(request.data?.email);
      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address."
        );
      }
      const customer = await findShopifyCustomerByEmail(email);
      return {
        exists: customer != null,
        customer: customer,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "unavailable",
        "Unable to verify your account with Shopify. Please try again."
      );
    }
  }
);
async function getOrCreateFirebaseUser(email) {
  let user;
  try {
    user = await admin.auth().getUserByEmail(email);
    if (!user.emailVerified) {
      user = await admin.auth().updateUser(user.uid, {
        emailVerified: true,
      });
    }
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      throw error;
    }
    user = await admin.auth().createUser({
      email,
      emailVerified: true,
    });
  }
  return user;
}

// Creates or reuses a Firebase user WITHOUT verifying their email.
// OTP login remains responsible for email verification.

// Creates a Firebase user for signup or reuses an existing
// unverified account. OTP login remains responsible for verification.
async function getOrCreateFirebaseUserForSignup(email) {
  const normalizedEmail = normalizeEmail(email);

  let existingUser;

  try {
    existingUser = await admin.auth().getUserByEmail(normalizedEmail);
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      console.error("Firebase signup lookup failed:", error);
      throw error;
    }
  }

  // Reuse an existing unverified Firebase account.
  if (existingUser) {
    if (existingUser.emailVerified) {
      throw new HttpsError(
        "already-exists",
        "A Malia app account already exists with this email. Please log in."
      );
    }

    if (existingUser.disabled) {
      throw new HttpsError(
        "permission-denied",
        "This account is disabled. Please contact support."
      );
    }

    console.log("SIGNUP: Reusing existing unverified Firebase user.", {
      uid: existingUser.uid,
    });

    return {
      user: existingUser,
      created: false,
    };
  }

  // Create a new Firebase user when no account exists.
  try {
    const user = await admin.auth().createUser({
      email: normalizedEmail,
      emailVerified: false,
      disabled: false,
    });

    console.log("SIGNUP: Firebase user created.", {
      uid: user.uid,
    });

    return {
      user,
      created: true,
    };
  } catch (error) {
    console.error("Firebase signup creation failed:", {
      code: error.code,
      message: error.message,
    });

    if (error.code === "auth/email-already-exists") {
      throw new HttpsError(
        "already-exists",
        "An account with this email already exists. Please log in."
      );
    }

    throw error;
  }
}

exports.createShopifyCustomer = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
    ],
  },
  async (request) => {
    let firebaseUser = null;
    let createdFirebaseUser = false;
    let shopifyCustomerCreated = false;

    try {
      const email = normalizeEmail(request.data?.email);
      const firstName = String(request.data?.firstName || "").trim();
      const lastName = String(request.data?.lastName || "").trim();
      const phone = String(request.data?.phone || "").trim();

      const smsMarketingConsent =
        request.data?.smsMarketingConsent === true;

      const emailMarketingConsent =
        request.data?.emailMarketingConsent === true;

      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address."
        );
      }

      if (firstName.length < 2 || lastName.length < 2) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid first and last name."
        );
      }

      if (!/^\+[1-9]\d{7,14}$/.test(phone)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid international phone number."
        );
      }

      // STEP 1: Check whether the Shopify customer already exists.
      const existingCustomer = await findShopifyCustomerByEmail(email);

      if (existingCustomer) {
        throw new HttpsError(
          "already-exists",
          "An account with this email address already exists."
        );
      }

      // STEP 2: Create or reuse the Firebase user.
      const firebaseResult =
        await getOrCreateFirebaseUserForSignup(email);

      firebaseUser = firebaseResult.user;
      createdFirebaseUser = firebaseResult.created;

      // STEP 3: Prepare Shopify customer information.
      const customerInput = {
        email,
        firstName,
        lastName,
        phone,
      };

      const consentTimestamp = new Date().toISOString();

      if (emailMarketingConsent) {
        customerInput.emailMarketingConsent = {
          marketingState: "SUBSCRIBED",
          marketingOptInLevel: "SINGLE_OPT_IN",
          consentUpdatedAt: consentTimestamp,
        };
      }

      if (smsMarketingConsent) {
        customerInput.smsMarketingConsent = {
          marketingState: "SUBSCRIBED",
          marketingOptInLevel: "SINGLE_OPT_IN",
          consentUpdatedAt: consentTimestamp,
        };
      }

      // STEP 4: Create Shopify customer using Admin GraphQL API.
      const accessToken = await getShopifyAdminToken();

      const mutation = `
        mutation CreateMaliaCustomer($input: CustomerInput!) {
          customerCreate(input: $input) {
            customer {
              id
              firstName
              lastName
              defaultEmailAddress {
                emailAddress
              }
              defaultPhoneNumber {
                phoneNumber
              }
            }
            userErrors {
              field
              message
            }
          }
        }
      `;

      const response = await fetch(SHOPIFY_GRAPHQL_URL, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-Shopify-Access-Token": accessToken,
        },
        body: JSON.stringify({
          query: mutation,
          variables: {
            input: customerInput,
          },
        }),
        signal: AbortSignal.timeout(15000),
      });

      const responseText = await response.text();

      let responseData;

      try {
        responseData = JSON.parse(responseText);
      } catch (error) {
        throw new Error(
          "Shopify returned an invalid customer creation response."
        );
      }

      if (!response.ok || responseData.errors) {
        throw new Error(
          "Shopify customer creation request failed."
        );
      }

      const result = responseData.data?.customerCreate;

      if (result?.userErrors?.length) {
        const messages = result.userErrors
          .map((item) => item.message)
          .join(", ");

        throw new HttpsError(
          "failed-precondition",
          messages || "Unable to create the Shopify customer."
        );
      }

      const customer = result?.customer;

      if (!customer?.id) {
        throw new Error(
          "Shopify did not return a customer ID."
        );
      }

      shopifyCustomerCreated = true;

      // STEP 5: Create Firebase custom token.
      const customToken = await admin.auth().createCustomToken(
        firebaseUser.uid
      );

      return {
        success: true,
        customToken,
        firebaseUid: firebaseUser.uid,
        email: firebaseUser.email,
        customer: {
          id: customer.id,
          email: customer.defaultEmailAddress?.emailAddress || email,
          firstName: customer.firstName || firstName,
          lastName: customer.lastName || lastName,
          phone: customer.defaultPhoneNumber?.phoneNumber || phone,
        },
      };

    } catch (error) {
      // Roll back a newly created Firebase user if Shopify creation failed.
      if (
        createdFirebaseUser &&
        firebaseUser &&
        !shopifyCustomerCreated
      ) {
        try {
          await admin.auth().deleteUser(firebaseUser.uid);
        } catch (rollbackError) {
          console.error(
            "Firebase signup rollback failed:",
            rollbackError
          );
        }
      }

      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("createShopifyCustomer failed:", error);

      throw new HttpsError(
        "internal",
        "Unable to create your account. Please try again."
      );
    }
  }
);

function getEmailDocumentId(email) {
  return crypto.createHash("sha256")
    .update(normalizeEmail(email))
    .digest("hex");
}

function createOtpHash(email, otp) {
  return crypto.createHmac("sha256", OTP_HASH_SECRET.value())
    .update(`${normalizeEmail(email)}:${otp}`)
    .digest("hex");
}

function hashesMatch(a, b) {
  if (
    typeof a !== "string" ||
    typeof b !== "string" ||
    !/^[a-f0-9]{64}$/i.test(a) ||
    !/^[a-f0-9]{64}$/i.test(b)
  ) {
    return false;
  }

  return crypto.timingSafeEqual(
    Buffer.from(a, "hex"),
    Buffer.from(b, "hex")
  );
}

exports.sendOtpEmail = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      GMAIL_EMAIL,
      GMAIL_PASSWORD,
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
      OTP_HASH_SECRET,
    ],
  },
  async (request) => {
    const db = admin.firestore();

    try {
      const email = normalizeEmail(request.data?.email);

      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address."
        );
      }

      const emailId = getEmailDocumentId(email);
      const rateRef = db.collection("otpRateLimits").doc(emailId);

      const now = Date.now();
      const windowMs = 15 * 60 * 1000;
      const cooldownMs = 60 * 1000;
      const maxSends = 3;

      // Atomically enforce resend cooldown and sending limits.
      const rateResult = await db.runTransaction(async (tx) => {
        const snapshot = await tx.get(rateRef);
        const previous = snapshot.exists ? snapshot.data() : {};

        const windowStartedAt = Number(previous.windowStartedAt || 0);
        const lastSentAt = Number(previous.lastSentAt || 0);

        const sameWindow =
          now - windowStartedAt < windowMs;

        const sendCount = sameWindow
          ? Number(previous.sendCount || 0)
          : 0;

        if (lastSentAt && now - lastSentAt < cooldownMs) {
          return {
            error: "cooldown",
            remaining: Math.ceil(
              (cooldownMs - (now - lastSentAt)) / 1000
            ),
          };
        }

        if (sendCount >= maxSends) {
          return { error: "limit" };
        }

        tx.set(rateRef, {
          windowStartedAt: sameWindow ? windowStartedAt : now,
          sendCount: sendCount + 1,
          lastSentAt: now,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        return { success: true };
      });

      if (rateResult.error === "cooldown") {
        throw new HttpsError(
          "resource-exhausted",
          `Please wait ${rateResult.remaining} seconds before requesting another code.`
        );
      }

      if (rateResult.error === "limit") {
        throw new HttpsError(
          "resource-exhausted",
          "Too many OTP requests. Please try again after 15 minutes."
        );
      }

      const customer = await findShopifyCustomerByEmail(email);

      if (!customer) {
        throw new HttpsError(
          "not-found",
          "No Malia Extensions customer account was found with this email address."
        );
      }

      const otp = crypto.randomInt(100000, 1000000).toString();
      const otpHash = createOtpHash(email, otp);
      const expiry = Date.now() + 5 * 60 * 1000;

      const otpRef = db.collection("otps").doc(emailId);

      await otpRef.set({
        otpHash,
        expiry,
        attempts: 0,
        status: "pending",
        shopifyCustomer: customer,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      const senderEmail = GMAIL_EMAIL.value();
      const senderPassword = GMAIL_PASSWORD.value();

      if (!senderEmail || !senderPassword) {
        throw new Error("Gmail credentials are missing.");
      }

      const transporter = nodemailer.createTransport({
        service: "gmail",
        auth: {
          user: senderEmail,
          pass: senderPassword,
        },
      });

      await transporter.sendMail({
        from: `"Malia Extensions" <${senderEmail}>`,
        to: email,
        subject: "Your Malia Extensions Verification Code",
        html: `
          <div style="font-family:Arial,sans-serif;background:#f4f6f8;padding:20px;">
            <div style="max-width:500px;margin:auto;background:#ffffff;
              padding:25px;border-radius:10px;text-align:center;">
              <h2 style="color:#222;">Malia Extensions</h2>
              <p style="font-size:14px;color:#555;">
                Use this verification code to sign in to your account.
              </p>
              <div style="font-size:28px;font-weight:bold;letter-spacing:5px;
                background:#f0f0f0;padding:12px;border-radius:8px;
                margin:20px 0;display:inline-block;">
                ${otp}
              </div>
              <p style="font-size:12px;color:#888;">
                This code expires in 5 minutes. Do not share it with anyone.
              </p>
              <hr style="margin:20px 0;" />
              <p style="font-size:11px;color:#aaa;">
                © ${new Date().getFullYear()} Malia Extensions
              </p>
            </div>
          </div>
        `,
      });

      return {
        success: true,
        message: "OTP sent successfully.",
        customer,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("sendOtpEmail failed:", error.message);

      throw new HttpsError(
        "unavailable",
        "Unable to send verification email. Please try again."
      );
    }
  }
);

exports.verifyOtpEmail = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
      OTP_HASH_SECRET,
    ],
  },
  async (request) => {
    const db = admin.firestore();

    let verificationId;
    let otpRef;

    try {
      const email = normalizeEmail(request.data?.email);
      const userOtp = String(request.data?.otp || "").trim();

      if (!isValidEmail(email) || !/^\d{6}$/.test(userOtp)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email and six-digit OTP."
        );
      }

      otpRef = db.collection("otps").doc(getEmailDocumentId(email));

      const candidateHash = createOtpHash(email, userOtp);
      verificationId = crypto.randomUUID();

      // Atomically check attempts and reserve the OTP for one verifier.
      const result = await db.runTransaction(async (tx) => {
        const snapshot = await tx.get(otpRef);

        if (!snapshot.exists) {
          return { error: "missing" };
        }

        const data = snapshot.data();
        const now = Date.now();

        if (!data || !data.otpHash || !data.shopifyCustomer) {
          tx.delete(otpRef);
          return { error: "invalid" };
        }

        if (Number(data.expiry) <= now) {
          tx.delete(otpRef);
          return { error: "expired" };
        }

        if (
          data.status === "verifying" &&
          Number(data.lockUntil || 0) > now
        ) {
          return { error: "busy" };
        }

        const attempts = Number(data.attempts || 0);

        if (attempts >= 5) {
          tx.delete(otpRef);
          return { error: "limit" };
        }

        if (!hashesMatch(data.otpHash, candidateHash)) {
          const nextAttempts = attempts + 1;

          if (nextAttempts >= 5) {
            tx.delete(otpRef);
            return { error: "limit" };
          }

          tx.update(otpRef, { attempts: nextAttempts });

          return { error: "wrong" };
        }

        tx.update(otpRef, {
          status: "verifying",
          verificationId,
          lockUntil: now + 90 * 1000,
        });

        return {
          success: true,
          shopifyCustomer: data.shopifyCustomer,
        };
      });

      const errors = {
        missing: ["not-found", "OTP not found. Please request a new OTP."],
        invalid: ["failed-precondition", "Invalid verification data. Please request a new OTP."],
        expired: ["deadline-exceeded", "Your OTP has expired. Please request a new OTP."],
        busy: ["already-exists", "Your OTP is already being verified. Please wait."],
        wrong: ["permission-denied", "Invalid OTP. Please try again."],
        limit: ["resource-exhausted", "Too many incorrect attempts. Please request a new OTP."],
      };

      if (result.error) {
        const [code, message] = errors[result.error];
        throw new HttpsError(code, message);
      }

      let customer;

      try {
        customer = await findShopifyCustomerByEmail(email);
      } catch (error) {
        // Allow a retry with the same OTP if Shopify is temporarily unavailable.
        await db.runTransaction(async (tx) => {
          const snapshot = await tx.get(otpRef);

          if (
            snapshot.exists &&
            snapshot.data().verificationId === verificationId
          ) {
            tx.update(otpRef, {
              status: "pending",
              verificationId: admin.firestore.FieldValue.delete(),
              lockUntil: admin.firestore.FieldValue.delete(),
            });
          }
        });

        throw error;
      }

      if (
        !customer ||
        customer.id !== result.shopifyCustomer.id
      ) {
        await db.runTransaction(async (tx) => {
          const snapshot = await tx.get(otpRef);

          if (
            snapshot.exists &&
            snapshot.data().verificationId === verificationId
          ) {
            tx.delete(otpRef);
          }
        });

        throw new HttpsError(
          "permission-denied",
          "Your Malia Extensions customer account could not be verified. Please request a new OTP."
        );
      }

      const firebaseUser = await getOrCreateFirebaseUser(email);

      // Consume the OTP exactly once before issuing the Firebase token.
      await db.runTransaction(async (tx) => {
        const snapshot = await tx.get(otpRef);

        if (
          !snapshot.exists ||
          snapshot.data().verificationId !== verificationId ||
          snapshot.data().status !== "verifying"
        ) {
          throw new HttpsError(
            "failed-precondition",
            "OTP verification expired. Please request a new OTP."
          );
        }

        tx.delete(otpRef);
      });

      const customToken = await admin.auth().createCustomToken(
        firebaseUser.uid
      );

      return {
        success: true,
        customToken,
        firebaseUid: firebaseUser.uid,
        email: firebaseUser.email,
        customer,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("verifyOtpEmail failed:", error.message);

      throw new HttpsError(
        "internal",
        "Unable to verify OTP. Please try again."
      );
    }
  }
);

exports.getCountries = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
  },
  async () => {
    try {
      const countries = Country.getAllCountries();

      return {
        countries: countries.map((country) => ({
          name: country.name,
          isoCode: country.isoCode,
        })),
      };
    } catch (error) {


      throw new HttpsError(
        "internal",
        "Unable to fetch countries."
      );
    }
  }
);
exports.getStatesByCountry = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
  },
  async (request) => {
    try {
      const countryCode = request.data?.countryCode;

      if (
        !countryCode ||
        typeof countryCode !== "string"
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Country code is required."
        );
      }

      const states = State.getStatesOfCountry(
        countryCode.toUpperCase()
      );

      return {
        states: states.map((state) => ({
          name: state.name,
          isoCode: state.isoCode,
        })),
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }



      throw new HttpsError(
        "internal",
        "Unable to fetch states."
      );
    }
  }
);
