const { setGlobalOptions } = require("firebase-functions");
const {onCall,onRequest,HttpsError,} = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");
const crypto = require("crypto");
const { Country, State } = require("country-state-city");
admin.initializeApp({projectId: "maliamobileapp-bc5e8",});
setGlobalOptions({ maxInstances: 10 });
const GMAIL_EMAIL = defineSecret("GMAIL_EMAIL");
const GMAIL_PASSWORD = defineSecret("GMAIL_PASSWORD");
const SHOPIFY_CLIENT_ID = defineSecret("SHOPIFY_CLIENT_ID");
const SHOPIFY_CLIENT_SECRET = defineSecret("SHOPIFY_CLIENT_SECRET");
const OTP_HASH_SECRET = defineSecret("OTP_HASH_SECRET");
const HELIUM_API_TOKEN = defineSecret("HELIUM_API_TOKEN");
const HELIUM_FLOW_SECRET = defineSecret("HELIUM_FLOW_SECRET");
const SHOPIFY_STORE_DOMAIN = "7b4ae8-00.myshopify.com";
const SHOPIFY_API_VERSION = "2026-10";
const SHOPIFY_TOKEN_URL = `https://${SHOPIFY_STORE_DOMAIN}/admin/oauth/access_token`;
const SHOPIFY_GRAPHQL_URL = `https://${SHOPIFY_STORE_DOMAIN}/admin/api/${SHOPIFY_API_VERSION}/graphql.json`;
const kajabiFunctions = require("./kajabiFunctions");
const cloudinaryFunctions = require("./cloudinaryFunctions");
const {getCloudinarySecrets,uploadProfileImage,deleteProfileImage,} = require("./cloudinaryService");
exports.getTestLessonVideoUrl = cloudinaryFunctions.getTestLessonVideoUrl;
exports.testKajabiConnection = kajabiFunctions.testKajabiConnection;
exports.getKajabiCourses = kajabiFunctions.getKajabiCourses;
exports.getKajabiCourseDetails = kajabiFunctions.getKajabiCourseDetails;
exports.checkKajabiCourseAccess = kajabiFunctions.checkKajabiCourseAccess;
let cachedShopifyToken = null;
let shopifyTokenExpiry = 0;
let tokenRequestInProgress = null;
let cachedGmailTransporter = null;

function getGmailTransporter() {
  if (cachedGmailTransporter) {
    return cachedGmailTransporter;
  }

  const senderEmail = GMAIL_EMAIL.value();
  const senderPassword = GMAIL_PASSWORD.value();

  if (!senderEmail || !senderPassword) {
    throw new Error("Gmail credentials are missing.");
  }

  cachedGmailTransporter = nodemailer.createTransport({
    service: "gmail",
    pool: true,
    maxConnections: 2,
    maxMessages: 100,
    auth: {
      user: senderEmail,
      pass: senderPassword,
    },
  });

  return cachedGmailTransporter;
}
function normalizeEmail(email) {
  return String(email || "").trim().toLowerCase();
}
function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}
async function findProStylistApplicationByEmail(email) {
  const normalizedEmail = normalizeEmail(email);
  if (!isValidEmail(normalizedEmail)) {
    return null;
  }
  const snapshot = await admin.firestore().collection("proStylistApplications").where("email", "==", normalizedEmail).limit(20).get();
  if (snapshot.empty) {
    return null;
  }
  const applications = snapshot.docs.map((doc) => ({
    id: doc.id,
    ...doc.data(),
  }));
  const approved = applications.find((application) => application.status === "approved",);
  if (approved) {
    return approved;
  }
  return applications[0] || null;
}
async function findApprovedProStylistApplication(email) {
  const application = await findProStylistApplicationByEmail(email);
  if (!application || application.status !== "approved") {
    return null;
  }
  return application;
}
async function getShopifyAdminToken() {
  if (cachedShopifyToken && Date.now() < shopifyTokenExpiry - 5 * 60 * 1000) {
    return cachedShopifyToken;
  }
  if (tokenRequestInProgress) {
    return tokenRequestInProgress;
  }
  tokenRequestInProgress = (async () => {
    const clientId = SHOPIFY_CLIENT_ID.value();
    const clientSecret = SHOPIFY_CLIENT_SECRET.value();
    if (!clientId || !clientSecret) {
      throw new Error("Shopify Client ID or Client Secret is missing.");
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
        Accept: "application/json",
      },
      body,
      signal: AbortSignal.timeout(15000),
    });
    const responseText = await response.text();
    let responseData;
    try {
      responseData = JSON.parse(responseText);
    } catch (error) {
      throw new Error("Shopify token endpoint returned an invalid response.");
    }
    if (!response.ok || !responseData.access_token) {
      throw new Error("Unable to authenticate with Shopify Admin API.");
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
      Accept: "application/json",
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
    throw new Error("Shopify customer API returned an invalid response.");
  }
  if (!response.ok) {
    throw new Error("Shopify customer lookup failed.");
  }
  if (data.errors) {
    throw new Error("Shopify customer GraphQL query failed.");
  }
  const customers = data.data?.customers?.nodes || [];
  const customer = customers.find(
    (item) => normalizeEmail(item.email) === normalizedEmail,
  );
  if (!customer) {
    return null;
  }
  return customer;
}
async function callShopifyGraphQL(query, variables = {}) {
  const accessToken = await getShopifyAdminToken();
  const response = await fetch(SHOPIFY_GRAPHQL_URL, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Accept: "application/json",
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
    throw new Error("Shopify profile request failed.");
  }
  return responseData.data;
}
async function uploadImageToShopify({ uid, base64Data, mimeType }) {
  const extensions = {
    "image/jpeg": "jpg",
    "image/png": "png",
    "image/webp": "webp",
  };
  const extension = extensions[mimeType];
  if (!extension) {
    throw new HttpsError(
      "invalid-argument",
      "Only JPEG, PNG, and WebP images are supported.",
    );
  }
  const buffer = Buffer.from(base64Data, "base64");
  if (!buffer.length || buffer.length > 4 * 1024 * 1024) {
    throw new HttpsError(
      "invalid-argument",
      "Profile image must be smaller than 4 MB.",
    );
  }
  const filename = `customer-${uid}-profile.${extension}`;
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
      input: [
        {
          filename,
          mimeType,
          httpMethod: "POST",
          resource: "IMAGE",
        },
      ],
    },
  );
  const staged = stagedData?.stagedUploadsCreate;
  if (staged?.userErrors?.length || !staged?.stagedTargets?.length) {
    throw new Error(
      staged?.userErrors?.map((e) => e.message).join(", ") ||
        "Shopify could not prepare the image upload.",
    );
  }
  const target = staged.stagedTargets[0];
  const form = new FormData();
  for (const parameter of target.parameters) {
    form.append(parameter.name, parameter.value);
  }
  form.append("file", new Blob([buffer], { type: mimeType }), filename);
  const uploadResponse = await fetch(target.url, {
    method: "POST",
    body: form,
  });
  if (!uploadResponse.ok) {
    throw new Error(`Shopify image upload failed: ${uploadResponse.status}`);
  }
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
      files: [
        {
          alt: `Customer profile photo ${uid}`,
          contentType: "IMAGE",
          originalSource: target.resourceUrl,
        },
      ],
    },
  );
  const fileResult = fileData?.fileCreate;
  if (fileResult?.userErrors?.length || !fileResult?.files?.length) {
    throw new Error(
      fileResult?.userErrors?.map((e) => e.message).join(", ") ||
        "Shopify could not create the profile image.",
    );
  }
  return fileResult.files[0].id;
}
async function saveCustomerProfileMetaobject({ uid, customerId, imageFileId }) {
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
    },
  );
  const result = metaobjectData?.metaobjectUpsert;
  if (result?.userErrors?.length || !result?.metaobject?.id) {
    throw new Error(
      result?.userErrors?.map((e) => e.message).join(", ") ||
        "Could not save customer profile Metaobject.",
    );
  }
  const metaobjectId = result.metaobject.id;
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
      metafields: [
        {
          ownerId: customerId,
          namespace: "custom",
          key: "customer_profile",
          type: "metaobject_reference",
          value: metaobjectId,
        },
      ],
    },
  );
  const linkResult = linkData?.metafieldsSet;
  if (linkResult?.userErrors?.length) {
    throw new Error(linkResult.userErrors.map((e) => e.message).join(", "));
  }
  return metaobjectId;
}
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
          "Please sign in to upload a profile photo.",
        );
      }
      const uid = request.auth.uid;
      const mimeType = String(request.data?.mimeType || "");
      const base64Data = String(request.data?.base64Data || "");
      if (!["image/jpeg", "image/png", "image/webp"].includes(mimeType)) {
        throw new HttpsError(
          "invalid-argument",
          "Only JPEG, PNG, and WebP images are supported.",
        );
      }
      if (!base64Data || !/^[A-Za-z0-9+/]+={0,2}$/.test(base64Data)) {
        throw new HttpsError("invalid-argument", "Invalid image data.");
      }
      const imageBuffer = Buffer.from(base64Data, "base64");
      if (imageBuffer.length === 0 || imageBuffer.length > 4 * 1024 * 1024) {
        throw new HttpsError(
          "invalid-argument",
          "Profile photo must be smaller than 4 MB.",
        );
      }
      const isJpeg =
        mimeType === "image/jpeg" &&
        imageBuffer[0] === 0xff &&
        imageBuffer[1] === 0xd8 &&
        imageBuffer[2] === 0xff;
      const isPng =
        mimeType === "image/png" &&
        imageBuffer
          .subarray(0, 8)
          .equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]));
      const isWebp =
        mimeType === "image/webp" &&
        imageBuffer.toString("ascii", 0, 4) === "RIFF" &&
        imageBuffer.toString("ascii", 8, 12) === "WEBP";
      if (!isJpeg && !isPng && !isWebp) {
        throw new HttpsError(
          "invalid-argument",
          "The uploaded file is not a valid supported image.",
        );
      }
      const customer = await getAuthenticatedShopifyCustomer(uid);
      const uploaded = await uploadProfileImage(uid, mimeType, base64Data);
      if (!uploaded?.secureUrl) {
        throw new Error("Cloudinary did not return an image URL.");
      }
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
        },
      );
      const saveResult = result?.metafieldsSet;
      if (saveResult?.userErrors?.length || !saveResult?.metafields?.length) {
        try {
          await deleteProfileImage(uid);
        } catch (cleanupError) {}
        if (saveResult?.userErrors?.length) {
          throw new HttpsError(
            "failed-precondition",
            saveResult.userErrors.map((item) => item.message).join(", "),
          );
        }
        throw new Error("Shopify did not save the profile image metafield.");
      }
      return {
        success: true,
        profilePhotoUrl: uploaded.secureUrl,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "internal",
        "Unable to upload your profile photo. Please try again.",
      );
    }
  },
);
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
          "Please sign in to remove your profile photo.",
        );
      }
      const customer = await getAuthenticatedShopifyCustomer(request.auth.uid);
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
        },
      );
      const deleteResult = result?.metafieldsDelete;
      if (deleteResult?.userErrors?.length) {
        throw new HttpsError(
          "failed-precondition",
          deleteResult.userErrors.map((item) => item.message).join(", "),
        );
      }
      try {
        await deleteProfileImage(request.auth.uid);
      } catch (cloudinaryError) {}
      return { success: true };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "internal",
        "Unable to remove your profile photo. Please try again.",
      );
    }
  },
);
async function getAuthenticatedShopifyCustomer(uid) {
  const db = admin.firestore();
  const linkRef = db.collection("shopifyCustomerLinks").doc(uid);
  const firebaseUser = await admin.auth().getUser(uid);
  const email = normalizeEmail(firebaseUser.email);
  console.log("[SHOPIFY CUSTOMER LOOKUP] Started", {
      uid,
      email,
      emailVerified: firebaseUser.emailVerified,
  });
  if (!isValidEmail(email)) {
    throw new HttpsError(
      "failed-precondition",
      "Your account does not have a valid email address.",
    );
  }
  const linkSnapshot = await linkRef.get();
  console.log("[SHOPIFY CUSTOMER LOOKUP] Link document", {
      exists: linkSnapshot.exists,
      customerId: linkSnapshot.data()?.customerId || null,
  });

  if (linkSnapshot.exists) {
    const cachedCustomerId = linkSnapshot.data()?.customerId;

    if (cachedCustomerId) {
      const cachedData = await callShopifyGraphQL(
        `
          query VerifyLinkedShopifyCustomer($id: ID!) {
            customer(id: $id) {
              id
              email
            }
          }
        `,
        { id: cachedCustomerId },
      );

      const cachedCustomer = cachedData?.customer;

      console.log("[SHOPIFY CUSTOMER LOOKUP] Cached customer result", {
        uid,
        cachedCustomerFound: !!cachedCustomer?.id,
        cachedCustomerId: cachedCustomer?.id || null,
        cachedEmailMatches:
          !!cachedCustomer?.email &&
          normalizeEmail(cachedCustomer.email) === email,
      });
      if (
        cachedCustomer?.id &&
        normalizeEmail(cachedCustomer.email) === email
      ) {
        return { id: cachedCustomer.id };
      }
    }
  }
  const customer = await findShopifyCustomerByEmail(email);
  console.log("[SHOPIFY CUSTOMER LOOKUP] Email search result", {
    uid,
    customerFound: !!customer?.id,
    customerId: customer?.id || null,
  });
  if (!customer) {
    throw new HttpsError(
      "not-found",
      "No Shopify customer account was found for your email address.",
    );
  }
  await linkRef.set(
    {
      customerId: customer.id,
      email,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  return customer;
}
exports.syncGoogleCustomerToShopify = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError("unauthenticated", "Please sign in first.");
      }
      console.log("[GOOGLE SHOPIFY SYNC] Request received", {
        uid: request.auth.uid,
      });
      const uid = request.auth.uid;
      const firebaseUser = await admin.auth().getUser(uid);
      if (!firebaseUser.email || !firebaseUser.emailVerified) {
        throw new HttpsError(
          "failed-precondition",
          "A verified email address is required to link your Shopify account.",
        );
      }
      const customer = await getAuthenticatedShopifyCustomer(uid);
      if (!customer?.id) {
        throw new HttpsError(
          "not-found",
          "Your Shopify customer account could not be found.",
        );
      }
      return {
        success: true,
        customerId: customer.id,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "internal",
        "Unable to link your Shopify account. Please try again.",
      );
    }
  },
);
exports.getCustomerProfile = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to view your profile.",
        );
      }
      console.log("[GET CUSTOMER PROFILE] Request received", {
        uid: request.auth.uid,
      });
      const customer = await getAuthenticatedShopifyCustomer(request.auth.uid);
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
        { id: customer.id },
      );
      const shopifyCustomer = data?.customer;
      if (!shopifyCustomer) {
        throw new HttpsError(
          "not-found",
          "Your Shopify customer profile could not be found.",
        );
      }
      const profileDoc = await admin
        .firestore()
        .collection("users")
        .doc(request.auth.uid)
        .collection("profile")
        .doc("details")
        .get();
      const profileData = profileDoc.exists ? profileDoc.data() : {};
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
        { id: customer.id },
      );
      const profileImageUrl =
        profileImageData?.customer?.metafield?.value || "";
      return {
        success: true,
        customer: {
          id: shopifyCustomer.id,
          firstName: shopifyCustomer.firstName || "",
          lastName: shopifyCustomer.lastName || "",
          email: shopifyCustomer.defaultEmailAddress?.emailAddress || "",
          phone: shopifyCustomer.defaultPhoneNumber?.phoneNumber || "",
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
      throw new HttpsError(
        "internal",
        "Unable to load your profile. Please try again.",
      );
    }
  },
);
exports.createSocialShopifyCustomer = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError("unauthenticated", "Please sign in first.");
      }
      const uid = request.auth.uid;
      const firebaseUser = await admin.auth().getUser(uid);
      const email = normalizeEmail(firebaseUser.email);
      if (!isValidEmail(email) || !firebaseUser.emailVerified) {
        throw new HttpsError(
          "failed-precondition",
          "A verified email address is required.",
        );
      }
      const firstName = String(request.data?.firstName || "").trim();
      const lastName = String(request.data?.lastName || "").trim();
      const phone = String(request.data?.phone || "").trim();
      const validPhone = /^\+[1-9]\d{7,14}$/.test(phone);
      const smsMarketingConsent = request.data?.smsMarketingConsent === true;
      const emailMarketingConsent = request.data?.emailMarketingConsent === true;
      const loginType = ["google", "apple"].includes(request.data?.loginType)        ? request.data.loginType        : "social";
      const db = admin.firestore();
      const linkRef = db.collection("shopifyCustomerLinks").doc(uid);
      const existingCustomer = await findShopifyCustomerByEmail(email);

      if (existingCustomer?.id) {
        throw new HttpsError(
          "already-exists",
          "An account already exists with this email address. Please log in.",
        );
      }

      let customer = null;
      if (!customer) {
        const customerInput = {
          email,
        };
        if (firstName) {
          customerInput.firstName = firstName;
        }
        if (lastName) {
          customerInput.lastName = lastName;
        }
        if (validPhone) {
          customerInput.phone = phone;
        }
        const consentTimestamp = new Date().toISOString();
        if (emailMarketingConsent) {
          customerInput.emailMarketingConsent = {
            marketingState: "SUBSCRIBED",
            marketingOptInLevel: "SINGLE_OPT_IN",
            consentUpdatedAt: consentTimestamp,
          };
        }
        if (smsMarketingConsent && validPhone) {
          customerInput.smsMarketingConsent = {
            marketingState: "SUBSCRIBED",
            marketingOptInLevel: "SINGLE_OPT_IN",
            consentUpdatedAt: consentTimestamp,
          };
        }
        const data = await callShopifyGraphQL(
          `
            mutation CreateSocialMaliaCustomer(
              $input: CustomerInput!
            ) {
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
          `,
          { input: customerInput },
        );
        const result = data?.customerCreate;
        if (result?.userErrors?.length) {
          const existingCustomer = await findShopifyCustomerByEmail(email);

          if (existingCustomer?.id) {
            throw new HttpsError(
              "already-exists",
              "An account already exists with this email address. Please log in.",
            );
          }

          throw new HttpsError(
            "failed-precondition",
            result.userErrors.map((item) => item.message).join(", ") ||
              "Unable to create your Shopify customer.",
          );
        } else {
          customer = result?.customer;
        }
      }
      if (!customer?.id) {
        throw new HttpsError(
          "internal",
          "Shopify did not return a customer ID.",
        );
      }
      await linkRef.set(
        {
          customerId: customer.id,
          email,
          loginType,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      return {
        success: true,
        customerId: customer.id,
        alreadyLinked: false,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "internal",
        "Unable to create your account. Please try again.",
      );
    }
  },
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

exports.updateCustomerProfile = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      console.log("[PROFILE UPDATE] Request started.");

      // 1. Authentication
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to update your profile.",
        );
      }

      const firstName = String(request.data?.firstName || "").trim();
      const lastName = String(request.data?.lastName || "").trim();
      const phone = String(request.data?.phone || "").trim();
      const dateOfBirth = String(request.data?.dateOfBirth || "").trim();

      console.log("[PROFILE UPDATE] Validating profile fields.");

      // 2. First name is required
      if (firstName.length < 2) {
        throw new HttpsError(
          "invalid-argument",
          "Please enter a valid first name.",
        );
      }

      // 3. Last name is required
      if (lastName.length < 2) {
        throw new HttpsError(
          "invalid-argument",
          "Please enter a valid last name.",
        );
      }

      // 4. Phone is optional.
      // Validate only if the user entered a phone number.
      if (phone &&
          !/^\+[1-9]\d{7,14}$/.test(phone)) {
        throw new HttpsError(
          "invalid-argument",
          "Please enter a valid international phone number.",
        );
      }

      // 5. Date of birth is optional.
      // If provided, it must be a valid past date.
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
            "Please provide a valid date of birth.",
          );
        }
      }

      console.log("[PROFILE UPDATE] Validation successful.");

      // 6. Get authenticated Shopify customer
      const customer = await getAuthenticatedShopifyCustomer(
        request.auth.uid,
      );

      // 7. Build Shopify update input.
      // Email is intentionally not included.
      const customerInput = {
        id: customer.id,
        firstName,
        lastName,
      };

      // Only update phone when a non-empty value is provided.
      // Otherwise preserve the existing Shopify phone number.
      if (phone) {
        customerInput.phone = phone;
      }

      console.log("[PROFILE UPDATE] Updating Shopify customer.");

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
          input: customerInput,
        },
      );

      const result = data?.customerUpdate;

      if (result?.userErrors?.length) {
        const messages = result.userErrors
          .map((item) => item.message)
          .join(", ");

        throw new HttpsError(
          "failed-precondition",
          messages || "Shopify could not update your profile.",
        );
      }

      if (!result?.customer) {
        throw new Error("Shopify did not return the updated customer.");
      }

      console.log("[PROFILE UPDATE] Shopify customer updated.");

      // 8. Save optional date of birth in Firestore.
      const profileRef = admin
        .firestore()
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
        // Empty DOB clears the previously saved DOB.
        profileUpdate.dateOfBirth =
          admin.firestore.FieldValue.delete();
      }

      await profileRef.set(profileUpdate, { merge: true });

      console.log("[PROFILE UPDATE] Firestore profile updated.");

      // 9. Return updated customer information.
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
      console.error("[PROFILE UPDATE] Error:", error);

      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        "internal",
        "Unable to update your profile. Please try again.",
      );
    }
  },
);

exports.checkShopifyCustomerByEmail = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      const email = normalizeEmail(request.data?.email);
      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address.",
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
        "Unable to verify your account with Shopify. Please try again.",
      );
    }
  },
);
async function getOrCreateFirebaseUser(email) {
  const normalizedEmail = normalizeEmail(email);

  if (!isValidEmail(normalizedEmail)) {
    throw new HttpsError(
      "invalid-argument",
      "Please provide a valid email address."
    );
  }

  let user;

  try {
    user = await admin.auth().getUserByEmail(normalizedEmail);

    // Reject disabled Firebase accounts.
    if (user.disabled) {
      throw new HttpsError(
        "permission-denied",
        "This account is disabled. Please contact support."
      );
    }

    // OTP verification establishes ownership of this email.
    if (!user.emailVerified) {
      user = await admin.auth().updateUser(user.uid, {
        emailVerified: true,
      });
    }
  } catch (error) {
    if (error instanceof HttpsError) {
      throw error;
    }

    if (error.code !== "auth/user-not-found") {
      throw error;
    }

    user = await admin.auth().createUser({
      email: normalizedEmail,
      emailVerified: true,
      disabled: false,
    });
  }

  if (user.disabled) {
    throw new HttpsError(
      "permission-denied",
      "This account is disabled. Please contact support."
    );
  }

  return user;
}
async function getOrCreateFirebaseUserForSignup(email) {
  const normalizedEmail = normalizeEmail(email);
  let existingUser;
  try {
    existingUser = await admin.auth().getUserByEmail(normalizedEmail);
  } catch (error) {
    if (error.code !== "auth/user-not-found") {
      throw error;
    }
  }
  if (existingUser) {
    if (existingUser.emailVerified) {
      throw new HttpsError(
        "already-exists",
        "A Malia app account already exists with this email. Please log in.",
      );
    }
    if (existingUser.disabled) {
      throw new HttpsError(
        "permission-denied",
        "This account is disabled. Please contact support.",
      );
    }
    return {
      user: existingUser,
      created: false,
    };
  }
  try {
    const user = await admin.auth().createUser({
      email: normalizedEmail,
      emailVerified: false,
      disabled: false,
    });
    return {
      user,
      created: true,
    };
  } catch (error) {
    if (error.code === "auth/email-already-exists") {
      throw new HttpsError(
        "already-exists",
        "An account with this email already exists. Please log in.",
      );
    }
    throw error;
  }
}
exports.sendTestPushNotification = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    serviceAccount: "malia-fcm-sender@maliamobileapp-bc5e8.iam.gserviceaccount.com",
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to test push notifications.",
        );
      }
      const uid = request.auth.uid;
      const tokensSnapshot = await admin.firestore().collection("users").doc(uid).collection("fcmTokens").where("enabled", "==", true).get();
      if (tokensSnapshot.empty) {
        throw new HttpsError(
          "failed-precondition",
          "No registered notification devices were found.",
        );
      }
      const tokenDocuments = tokensSnapshot.docs.filter((doc) => {
        const data = doc.data();
        return typeof data.token === "string" && data.token.length > 0;
      });
      if (tokenDocuments.length === 0) {
        throw new HttpsError(
          "failed-precondition",
          "No valid FCM registration tokens were found.",
        );
      }
      let successCount = 0;
      let failureCount = 0;
      const batchSize = 500;
      for (let i = 0; i < tokenDocuments.length; i += batchSize) {
        const batchDocuments = tokenDocuments.slice(i, i + batchSize);
        const tokens = batchDocuments.map((doc) => doc.data().token);
        const response = await admin.messaging().sendEachForMulticast({
          tokens,
          notification: {
            title: "Malia Extensions",
            body: "Your push notifications are working successfully!",
          },
          data: {
            type: "fcm_test",
          },
          apns: {
            payload: {
              aps: {
                sound: "default",
              },
            },
          },
        });
        successCount += response.successCount;
        failureCount += response.failureCount;
        const cleanupTasks = [];
        response.responses.forEach((result, index) => {
          if (!result.success) {
            const errorCode = result.error?.code;
            if (
              errorCode === "messaging/registration-token-not-registered" ||
              errorCode === "messaging/invalid-registration-token"
            ) {
              cleanupTasks.push(batchDocuments[index].ref.delete());
            }
          }
        });
        await Promise.all(cleanupTasks);
      }
      return {
        success: successCount > 0,
        totalDevices: tokenDocuments.length,
        successCount,
        failureCount,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError("internal", "Unable to send the test notification.");
    }
  },
);
exports.createShopifyCustomer = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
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
      const smsMarketingConsent = request.data?.smsMarketingConsent === true;
      const emailMarketingConsent = request.data?.emailMarketingConsent === true;
      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address.",
        );
      }
      if (firstName.length < 2 || lastName.length < 2) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid first and last name.",
        );
      }
      if (!/^\+[1-9]\d{7,14}$/.test(phone)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid international phone number.",
        );
      }
      const existingCustomer = await findShopifyCustomerByEmail(email);
      if (existingCustomer) {
        throw new HttpsError(
          "already-exists",
          "An account with this email address already exists.",
        );
      }
      const firebaseResult = await getOrCreateFirebaseUserForSignup(email);
      firebaseUser = firebaseResult.user;
      createdFirebaseUser = firebaseResult.created;
      const customerInput = {email,firstName,lastName,phone,};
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
          Accept: "application/json",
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
          "Shopify returned an invalid customer creation response.",
        );
      }
      if (!response.ok || responseData.errors) {
        throw new Error("Shopify customer creation request failed.");
      }
      const result = responseData.data?.customerCreate;
      if (result?.userErrors?.length) {
        const messages = result.userErrors
          .map((item) => item.message)
          .join(", ");
        throw new HttpsError(
          "failed-precondition",
          messages || "Unable to create the Shopify customer.",
        );
      }
      const customer = result?.customer;
      if (!customer?.id) {
        throw new Error("Shopify did not return a customer ID.");
      }
      shopifyCustomerCreated = true;
      const customToken = await admin
        .auth()
        .createCustomToken(firebaseUser.uid);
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
      if (createdFirebaseUser && firebaseUser && !shopifyCustomerCreated) {
        try {
          await admin.auth().deleteUser(firebaseUser.uid);
        } catch (rollbackError) {}
      }
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "internal",
        "Unable to create your account. Please try again.",
      );
    }
  },
);
exports.notifyHeliumCustomerApproved = onRequest(
  {
    region: "us-central1",
    secrets: [HELIUM_FLOW_SECRET],
    serviceAccount:
      "malia-fcm-sender@maliamobileapp-bc5e8.iam.gserviceaccount.com",
  },
  async (req, res) => {
    try {
      if (req.method !== "POST") {
        return res.status(405).json({ error: "Method not allowed." });
      }
      const providedSecret = req.get("x-malia-flow-secret");
      const expectedSecret = HELIUM_FLOW_SECRET.value();
      if (
        !providedSecret ||
        !crypto.timingSafeEqual(
          Buffer.from(providedSecret),
          Buffer.from(expectedSecret),
        )
      ) {
        return res.status(401).json({ error: "Unauthorized." });
      }
      const email = normalizeEmail(req.body?.email || req.body?.customer?.email,);
      if (!isValidEmail(email)) {
        return res
          .status(400)
          .json({ error: "Valid customer email is required." });
      }
      let firebaseUser;
      try {
        firebaseUser = await admin.auth().getUserByEmail(email);
      } catch (error) {
        if (error.code === "auth/user-not-found") {
          return res.status(200).json({
            success: true,
            notified: false,
            reason: "No Firebase account found.",
          });
        }
        throw error;
      }
      const uid = firebaseUser.uid;
      const tokenSnapshot = await admin.firestore().collection("users").doc(uid).collection("fcmTokens").where("enabled", "==", true).get();
      const tokenDocuments = tokenSnapshot.docs.filter((doc) => {
        const token = doc.data().token;
        return typeof token === "string" && token.length > 0;
      });
      if (tokenDocuments.length === 0) {
        return res.status(200).json({
          success: true,
          notified: false,
          reason: "No enabled notification devices found.",
        });
      }
      let successCount = 0;
      let failureCount = 0;
      for (let i = 0; i < tokenDocuments.length; i += 500) {
        const batch = tokenDocuments.slice(i, i + 500);
        const response = await admin.messaging().sendEachForMulticast({
          tokens: batch.map((doc) => doc.data().token),
          notification: {
            title: "Malia Extensions",
            body: "Your Pro Stylist account has been approved!",
          },
          data: {
            type: "pro_stylist_approved",
          },
          apns: {
            payload: {
              aps: { sound: "default" },
            },
          },
        });
        successCount += response.successCount;
        failureCount += response.failureCount;
        const cleanup = [];
        response.responses.forEach((result, index) => {
          const code = result.error?.code;
          if (
            !result.success &&
            (code === "messaging/registration-token-not-registered" ||
              code === "messaging/invalid-registration-token")
          ) {
            cleanup.push(batch[index].ref.delete());
          }
        });
        await Promise.all(cleanup);
      }
      return res.status(200).json({
        success: true,
        notified: successCount > 0,
        successCount,
        failureCount,
      });
    } catch (error) {
      return res.status(500).json({
        error: "Unable to process approval notification.",
      });
    }
  },
);
function getEmailDocumentId(email) {
  return crypto
    .createHash("sha256")
    .update(normalizeEmail(email))
    .digest("hex");
}
function createOtpHash(email, otp) {
  return crypto
    .createHmac("sha256", OTP_HASH_SECRET.value())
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
  return crypto.timingSafeEqual(Buffer.from(a, "hex"), Buffer.from(b, "hex"));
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

    let rateRef = null;
    let requestId = null;
    let reservationCreated = false;

    const totalStart = Date.now();

    try {
      // Performance measurement helper
      const markTime = (label, start) => {
        const duration = Date.now() - start;
        console.log("[OTP TIMING]", label, duration, "ms");
      };

      let stepStart = Date.now();

      // 1. Validate email
      const email = normalizeEmail(request.data?.email);

      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address."
        );
      }



// 2. Run Shopify and Pro Stylist lookups concurrently
const eligibilityStart = Date.now();
const shopifyLookupStart = Date.now();
const proStylistLookupStart = Date.now();

const [customer, approvedApplication] = await Promise.all([
  (async () => {
    try {
      return await findShopifyCustomerByEmail(email);
    } finally {
      markTime("shopify_customer_lookup", shopifyLookupStart);
    }
  })(),

  (async () => {
    try {
      return await findApprovedProStylistApplication(email);
    } finally {
      markTime("pro_stylist_lookup", proStylistLookupStart);
    }
  })(),
]);

markTime("eligibility_lookups_total", eligibilityStart);


      if (!customer && !approvedApplication) {
        throw new HttpsError(
          "not-found",
          "No eligible Malia Extensions account was found with this email address."
        );
      }

      // 3. Prepare rate-limit reservation
      const emailId = getEmailDocumentId(email);

      rateRef = db.collection("otpRateLimits").doc(emailId);

      requestId = crypto.randomUUID();

      const now = Date.now();

      const windowMs = 15 * 60 * 1000;
      const cooldownMs = 60 * 1000;
      const reservationMs = 5 * 60 * 1000;
      const maxSends = 3;

      stepStart = Date.now();

      // 4. Rate-limit transaction
      const rateResult = await db.runTransaction(async (tx) => {
        const snapshot = await tx.get(rateRef);

        const previous = snapshot.exists ? snapshot.data() : {};

        const windowStartedAt = Number(
          previous.windowStartedAt || 0
        );

        const lastSentAt = Number(previous.lastSentAt || 0);

        const reservationUntil = Number(
          previous.reservationUntil || 0
        );

        if (
          previous.reservationId &&
          reservationUntil > now
        ) {
          return {
            error: "pending",
            remaining: Math.ceil(
              (reservationUntil - now) / 1000
            ),
          };
        }

        const sameWindow = now - windowStartedAt < windowMs;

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
          windowStartedAt: sameWindow
            ? windowStartedAt
            : now,

          sendCount: sendCount + 1,
          lastSentAt,

          reservationId: requestId,
          reservationUntil: now + reservationMs,
          previousLastSentAt: lastSentAt,

          updatedAt:
            admin.firestore.FieldValue.serverTimestamp(),
        });

        return { success: true };
      });

      markTime("rate_limit_transaction", stepStart);

      if (!rateResult.success) {
        if (rateResult.error === "pending") {
          throw new HttpsError(
            "resource-exhausted",
            "Your previous verification email is still being processed. Please try again shortly."
          );
        }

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
      }

      reservationCreated = true;

      // 5. Generate OTP
      const otp = crypto.randomInt(100000, 1000000).toString();

      const otpHash = createOtpHash(email, otp);

      const expiry = Date.now() + 5 * 60 * 1000;

      const senderEmail = GMAIL_EMAIL.value();

      const transporter = getGmailTransporter();

      // Measure actual Gmail send duration separately
      stepStart = Date.now();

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

      markTime("gmail_send", stepStart);

      // 7. Save OTP and finalize rate-limit reservation
      const otpRef = db.collection("otps").doc(emailId);

      stepStart = Date.now();

      await db.runTransaction(async (tx) => {
        const rateSnapshot = await tx.get(rateRef);

        if (
          !rateSnapshot.exists ||
          rateSnapshot.data().reservationId !== requestId
        ) {
          throw new HttpsError(
            "failed-precondition",
            "Your verification request expired. Please request a new code."
          );
        }

        tx.set(otpRef, {
          otpHash,
          expiry,
          attempts: 0,
          status: "pending",
          requestId,

          shopifyCustomer: customer || null,

          approvedProStylistApplicationId:
            approvedApplication?.id || null,

          createdAt:
            admin.firestore.FieldValue.serverTimestamp(),
        });

        tx.update(rateRef, {
          lastSentAt: Date.now(),

          reservationId:
            admin.firestore.FieldValue.delete(),

          reservationUntil:
            admin.firestore.FieldValue.delete(),

          previousLastSentAt:
            admin.firestore.FieldValue.delete(),

          updatedAt:
            admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      markTime("otp_firestore_finalize", stepStart);

      reservationCreated = false;

      markTime("total_execution", totalStart);

      return {
        success: true,
        message: "OTP sent successfully.",
        customer: customer || null,
        isProStylist: approvedApplication != null,
      };

    } catch (error) {
      if (reservationCreated && rateRef && requestId) {
        try {
          await db.runTransaction(async (tx) => {
            const snapshot = await tx.get(rateRef);

            if (
              !snapshot.exists ||
              snapshot.data().reservationId !== requestId
            ) {
              return;
            }

            const data = snapshot.data();

            tx.update(rateRef, {
              sendCount: Math.max(
                0,
                Number(data.sendCount || 0) - 1
              ),

              lastSentAt: Number(
                data.previousLastSentAt || 0
              ),

              reservationId:
                admin.firestore.FieldValue.delete(),

              reservationUntil:
                admin.firestore.FieldValue.delete(),

              previousLastSentAt:
                admin.firestore.FieldValue.delete(),

              updatedAt:
                admin.firestore.FieldValue.serverTimestamp(),
            });
          });
        } catch (cleanupError) {
          console.error(
            "[sendOtpEmail] Failed to release rate-limit reservation:",
            cleanupError
          );
        }
      }

      markTime("failed_total_execution", totalStart);

      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("[sendOtpEmail] Failed:", error);

      throw new HttpsError(
        "unavailable",
        "Unable to send verification email. Please try again."
      );
    }
  }
);
exports.getCustomerAddresses = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      console.log(
        "[ADDRESS QA] ========== CREATE CUSTOMER ADDRESS =========="
      );

      console.log(
        "[ADDRESS QA] Firebase authenticated:",
        Boolean(request.auth)
      );

      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to view your addresses."
        );
      }

      const customer = await getAuthenticatedShopifyCustomer(
        request.auth.uid
      );

      console.log(
        "[ADDRESS QA] Shopify customer resolved:",
        Boolean(customer?.id)
      );

      console.log(
        "[ADDRESS QA] Fetching saved addresses from Shopify."
      );

      const data = await callShopifyGraphQL(
        `
          query GetCustomerAddresses($id: ID!) {
            customer(id: $id) {
              defaultAddress {
                id
              }
              addressesV2(first: 250) {
                edges {
                  node {
                    id
                    firstName
                    lastName
                    company
                    address1
                    address2
                    city
                    province
                    provinceCode
                    country
                    countryCodeV2
                    zip
                    phone
                  }
                }
              }
            }
          }
        `,
        {
          id: customer.id,
        }
      );

      console.log(
        "[ADDRESS QA] Shopify response received."
      );

      const shopifyCustomer = data?.customer;

      if (!shopifyCustomer) {
        throw new HttpsError(
          "not-found",
          "Shopify customer was not found."
        );
      }

      const addresses =
        shopifyCustomer.addressesV2?.edges?.map((edge) => ({
          ...edge.node,
          isDefault:
            edge.node.id === shopifyCustomer.defaultAddress?.id,
        })) || [];

      console.log(
        "[ADDRESS QA] Addresses fetched successfully:",
        addresses.length
      );

      console.log(
        "[ADDRESS QA] Default address available:",
        Boolean(shopifyCustomer.defaultAddress?.id)
      );

      console.log(
        "[ADDRESS QA] ========== GET ADDRESSES SUCCESS =========="
      );

      return {
        success: true,
        addresses,
        defaultAddressId:
          shopifyCustomer.defaultAddress?.id || null,
      };

    } catch (error) {
      console.error(
        "[ADDRESS QA] ========== GET ADDRESSES ERROR =========="
      );

      console.error("[ADDRESS QA] Error type:", error?.name);
      console.error("[ADDRESS QA] Error code:", error?.code);

      if (error instanceof ReferenceError) {
        console.error(
          "[ADDRESS QA] Error message:",
          error.message
        );

        console.error(
          "[ADDRESS QA] Stack trace:",
          error.stack
        );
      }

      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        "internal",
        "Unable to load your saved addresses."
      );
    }
  }
);
exports.createCustomerAddress = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      console.log(
        "[ADDRESS QA] ========== GET CUSTOMER ADDRESSES =========="
      );

      console.log(
        "[ADDRESS QA] Firebase authenticated:",
        Boolean(request.auth)
      );
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to save an address.",
        );
      }
      const input = request.data?.address || request.data || {};
      const address1 = String(input.address1 || "").trim();
      const city = String(input.city || "").trim();
      const countryCode = String(input.countryCode || "")
        .trim()
        .toUpperCase();
      const zip = String(input.zip || "").trim();
      if (!address1 || !city || !countryCode || !zip) {
        throw new HttpsError(
          "invalid-argument",
          "Address, city, country and postal code are required.",
        );
      }
      if (!/^[A-Z]{2}$/.test(countryCode)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid two-letter country code.",
        );
      }
      const address = {
        firstName: String(input.firstName || "").trim(),
        lastName: String(input.lastName || "").trim(),
        company: String(input.company || "").trim(),
        address1,
        address2: String(input.address2 || "").trim(),
        city,
        province: String(input.province || "").trim(),
        provinceCode: String(input.provinceCode || "").trim(),
        countryCode,
        zip,
        phone: String(input.phone || "").trim(),
      };
      Object.keys(address).forEach((key) => {
        if (address[key] === "") {
          delete address[key];
        }
      });
      console.log("[ADDRESS QA] Address payload prepared:", {
        countryCode: address.countryCode,
        hasFirstName: Boolean(address.firstName),
        hasLastName: Boolean(address.lastName),
        hasAddress: Boolean(address.address1),
        hasApartment: Boolean(address.address2),
        hasCity: Boolean(address.city),
        hasProvince: Boolean(address.province),
        hasProvinceCode: Boolean(address.provinceCode),
        hasPostalCode: Boolean(address.zip),
        hasPhone: Boolean(address.phone),
      });
      const customer = await getAuthenticatedShopifyCustomer(request.auth.uid);
      const setAsDefault = request.data?.setAsDefault === true || input.setAsDefault === true;
      console.log(
        "[ADDRESS QA] Shopify customer resolved:",
        Boolean(customer?.id)
      );

      console.log(
        "[ADDRESS QA] Set as default:",
        setAsDefault
      );

      console.log(
        "[ADDRESS QA] Sending address creation request to Shopify."
      );
      const data = await callShopifyGraphQL(
        `
              mutation CreateCustomerAddress(
                $customerId: ID!,
                $address: MailingAddressInput!,
                $setAsDefault: Boolean
              ) {
                customerAddressCreate(
                  customerId: $customerId,
                  address: $address,
                  setAsDefault: $setAsDefault
                ) {
                  address {
                    id
                    firstName
                    lastName
                    company
                    address1
                    address2
                    city
                    province
                    provinceCode
                    country
                    countryCodeV2
                    zip
                    phone
                  }
                  userErrors {
                    field
                    message
                  }
                }
              }
            `,
        {
          customerId: customer.id,
          address,
          setAsDefault,
        },
      );
      const result = data?.customerAddressCreate;
      console.log("[ADDRESS QA] Shopify response received:", {
        hasAddress: Boolean(result?.address?.id),
        userErrorCount: result?.userErrors?.length || 0,
      });
      if (result?.userErrors?.length) {
        throw new HttpsError(
          "failed-precondition",
          result.userErrors.map((item) => item.message).join(", "),
        );
      }
      if (!result?.address?.id) {
        throw new Error("Shopify did not return the created address.");
      }
      console.log(
        "[ADDRESS QA] Shopify address created successfully."
      );

      console.log(
        "[ADDRESS QA] Default address requested:",
        setAsDefault
      );

      console.log(
        "[ADDRESS QA] ========== CREATE ADDRESS SUCCESS =========="
      );
      return {
        success: true,
        address: {
          ...result.address,
          isDefault: setAsDefault,
        },
      };
    } catch (error) {
        console.error(
          "[ADDRESS QA] ========== CREATE ADDRESS ERROR =========="
        );

        console.error("[ADDRESS QA] Error type:", error?.name);
        console.error("[ADDRESS QA] Error code:", error?.code);

        if (error instanceof ReferenceError) {
          console.error("[ADDRESS QA] Error message:", error.message);
          console.error("[ADDRESS QA] Stack trace:", error.stack);
        }

        if (error instanceof HttpsError) {
          throw error;
        }

        throw new HttpsError(
          "internal",
          "Unable to save your address. Please try again."
        );
      }
  },
);
exports.updateCustomerAddress = onCall(
  {
    region: "us-central1",
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
    enforceAppCheck: false,
  },
  async (request) => {
    const startTime = Date.now();

    console.log(
      "[EDIT ADDRESS API] ========== UPDATE ADDRESS START =========="
    );

    try {
      // =====================================================
      // 1. AUTHENTICATE CUSTOMER
      // =====================================================

      if (
        !request.auth ||
        request.auth.token.firebase?.sign_in_provider === "anonymous"
      ) {
        console.warn(
          "[EDIT ADDRESS API] Authentication failed."
        );

        throw new HttpsError(
          "unauthenticated",
          "Please sign in to update your address."
        );
      }

      console.log(
        "[EDIT ADDRESS API] Firebase authentication successful."
      );

      // =====================================================
      // 2. VALIDATE REQUEST
      // =====================================================

      const addressId = String(
        request.data?.addressId || ""
      ).trim();

      const input = request.data?.address;

      if (!addressId) {
        throw new HttpsError(
          "invalid-argument",
          "Address ID is required."
        );
      }

      if (
        !addressId.startsWith(
          "gid://shopify/MailingAddress/"
        )
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Invalid Shopify address ID."
        );
      }

      if (
        !input ||
        typeof input !== "object" ||
        Array.isArray(input)
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Address details are required."
        );
      }

      console.log(
        "[EDIT ADDRESS API] Existing address ID available: true"
      );

      // =====================================================
      // 3. PREPARE ADDRESS PAYLOAD
      // =====================================================

      const address = {
        firstName: String(input.firstName || "").trim(),
        lastName: String(input.lastName || "").trim(),
        company: String(input.company || "").trim(),
        address1: String(input.address1 || "").trim(),
        address2: String(input.address2 || "").trim(),
        city: String(input.city || "").trim(),
        province: String(input.province || "").trim(),
        countryCode: String(input.countryCode || "")
          .trim()
          .toUpperCase(),
        zip: String(input.zip || "").trim(),
        phone: String(input.phone || "").trim(),
      };

      const requiredFields = [
        "firstName",
        "lastName",
        "address1",
        "city",
        "province",
        "countryCode",
        "zip",
        "phone",
      ];

      for (const field of requiredFields) {
        if (!address[field]) {
          console.warn(
            `[EDIT ADDRESS API] Required field missing: ${field}`
          );

          throw new HttpsError(
            "invalid-argument",
            `Address field ${field} is required.`
          );
        }
      }

      if (!/^[A-Z]{2}$/.test(address.countryCode)) {
        throw new HttpsError(
          "invalid-argument",
          "Invalid country code."
        );
      }

      if (!/^\+[1-9]\d{6,14}$/.test(address.phone)) {
        throw new HttpsError(
          "invalid-argument",
          "Invalid international phone number."
        );
      }

      console.log(
        "[EDIT ADDRESS API] Address payload validation passed."
      );

      console.log(
        "[EDIT ADDRESS API] Country:",
        address.countryCode
      );

      // =====================================================
      // 4. RESOLVE AUTHENTICATED SHOPIFY CUSTOMER
      // =====================================================

      console.log(
        "[EDIT ADDRESS API] Resolving Shopify customer."
      );

      const customer =
        await getAuthenticatedShopifyCustomer(
          request.auth.uid
        );

      const customerId =
        typeof customer === "string"
          ? customer
          : customer?.id || customer?.customerId;

      if (!customerId) {
        throw new HttpsError(
          "not-found",
          "Shopify customer not found."
        );
      }

      const customerGid = String(customerId).startsWith(
        "gid://shopify/Customer/"
      )
        ? String(customerId)
        : `gid://shopify/Customer/${customerId}`;

      console.log(
        "[EDIT ADDRESS API] Shopify customer resolved."
      );

      // =====================================================
      // 5. VERIFY ADDRESS OWNERSHIP
      // =====================================================

      const ownershipQuery = `
        query VerifyCustomerAddress($customerId: ID!) {
          customer(id: $customerId) {
            id

            defaultAddress {
              id
            }

            addressesV2(first: 250) {
              edges {
                node {
                  id
                }
              }
            }
          }
        }
      `;

      console.log(
        "[EDIT ADDRESS API] Verifying address ownership."
      );

      const ownershipResponse =
        await callShopifyGraphQL(
          ownershipQuery,
          {
            customerId: customerGid,
          }
        );

      const shopifyCustomer =
        ownershipResponse?.data?.customer ??
        ownershipResponse?.customer;

      if (!shopifyCustomer) {
        throw new HttpsError(
          "not-found",
          "Customer not found in Shopify."
        );
      }

      const existingAddresses =
        shopifyCustomer.addressesV2?.edges || [];

      const existingAddress =
        existingAddresses.find(
          (edge) => edge.node?.id === addressId
        );

      if (!existingAddress) {
        console.warn(
          "[EDIT ADDRESS API] Address ownership validation failed."
        );

        throw new HttpsError(
          "permission-denied",
          "You cannot update this address."
        );
      }

      const wasDefault =
        shopifyCustomer.defaultAddress?.id === addressId;

      console.log(
        "[EDIT ADDRESS API] Address ownership verified."
      );

      console.log(
        "[EDIT ADDRESS API] Existing default status:",
        wasDefault
      );

      // =====================================================
      // 6. UPDATE SHOPIFY ADDRESS
      // =====================================================

      const mutation = `
        mutation UpdateCustomerAddress(
          $customerId: ID!
          $addressId: ID!
          $address: MailingAddressInput!
        ) {
          customerAddressUpdate(
            customerId: $customerId
            addressId: $addressId
            address: $address
          ) {
            address {
              id
              firstName
              lastName
              company
              address1
              address2
              city
              province
              provinceCode
              country
              countryCodeV2
              zip
              phone
            }

            userErrors {
              field
              message
            }
          }
        }
      `;

      console.log(
        "[EDIT ADDRESS API] Sending Shopify update mutation."
      );

      const updateResponse =
        await callShopifyGraphQL(
          mutation,
          {
            customerId: customerGid,
            addressId: addressId,
            address: address,
          }
        );

      const result =
        updateResponse?.data?.customerAddressUpdate ??
        updateResponse?.customerAddressUpdate;

      if (!result) {
        throw new HttpsError(
          "internal",
          "Invalid response from Shopify."
        );
      }

      // =====================================================
      // 7. HANDLE SHOPIFY VALIDATION ERRORS
      // =====================================================

      if (result.userErrors?.length > 0) {
        console.warn(
          "[EDIT ADDRESS API] Shopify validation errors.",
          result.userErrors.map((error) => ({
            field: error.field,
          }))
        );

        throw new HttpsError(
          "invalid-argument",
          result.userErrors[0].message
        );
      }

      if (!result.address?.id) {
        throw new HttpsError(
          "internal",
          "Updated address was not returned by Shopify."
        );
      }

      if (result.address.id !== addressId) {
        throw new HttpsError(
          "internal",
          "Updated address ID does not match."
        );
      }

      // =====================================================
      // 8. RETURN UPDATED ADDRESS
      // =====================================================

      console.log(
        "[EDIT ADDRESS API] Shopify address updated successfully."
      );

      console.log(
        "[EDIT ADDRESS API] Updated address ID verified."
      );

      console.log(
        "[EDIT ADDRESS API] Total execution time:",
        `${Date.now() - startTime}ms`
      );

      console.log(
        "[EDIT ADDRESS API] ========== UPDATE ADDRESS SUCCESS =========="
      );

      return {
        success: true,
        message: "Address updated successfully.",
        address: {
          ...result.address,
          isDefault: wasDefault,
        },
      };
    } catch (error) {
      console.error(
        "[EDIT ADDRESS API] Update address failed.",
        {
          name: error.name,
          code: error.code || "unknown",
        }
      );

      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        "internal",
        "Unable to update address. Please try again."
      );
    }
  }
);
async function uploadLicenseToShopify({ uid, buffer, filename, mimeType }) {
  const allowedMimeTypes = ["application/pdf", "image/jpeg", "image/png"];
  if (!allowedMimeTypes.includes(mimeType)) {
    throw new HttpsError(
      "invalid-argument",
      "Only PDF, JPEG, and PNG license files are supported.",
    );
  }
  if (!buffer || buffer.length === 0 || buffer.length > 20 * 1024 * 1024) {
    throw new HttpsError(
      "invalid-argument",
      "License file must be smaller than 20 MB.",
    );
  }
  const safeFilename = `pro-stylist-${uid}-${Date.now()}-${filename.replace(/[^a-zA-Z0-9._-]/g, "_")}`;
  const stagedData = await callShopifyGraphQL(
    `
          mutation CreateLicenseUpload(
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
      input: [
        {
          filename: safeFilename,
          mimeType,
          httpMethod: "POST",
          resource: "FILE",
        },
      ],
    },
  );
  const stagedResult = stagedData?.stagedUploadsCreate;
  if (
    stagedResult?.userErrors?.length ||
    !stagedResult?.stagedTargets?.length
  ) {
    throw new Error(
      stagedResult?.userErrors?.map((e) => e.message).join(", ") ||
        "Shopify could not prepare the license upload.",
    );
  }
  const target = stagedResult.stagedTargets[0];
  const form = new FormData();
  for (const parameter of target.parameters) {
    form.append(parameter.name, parameter.value);
  }
  form.append("file", new Blob([buffer], { type: mimeType }), safeFilename);
  const uploadResponse = await fetch(target.url, {
    method: "POST",
    body: form,
    signal: AbortSignal.timeout(60000),
  });
  if (!uploadResponse.ok) {
    throw new Error(
      `Shopify staged license upload failed: ${uploadResponse.status}`,
    );
  }
  const fileData = await callShopifyGraphQL(
    `
          mutation CreateLicenseFile(
            $files: [FileCreateInput!]!
          ) {
            fileCreate(files: $files) {
              files {
                id
                fileStatus
                ... on GenericFile {
                  url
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
      files: [
        {
          alt: `Pro Stylist cosmetology license for applicant ${uid}`,
          contentType: "FILE",
          originalSource: target.resourceUrl,
          filename: safeFilename,
        },
      ],
    },
  );
  const result = fileData?.fileCreate;
  if (result?.userErrors?.length || !result?.files?.length) {
    throw new Error(
      result?.userErrors?.map((e) => e.message).join(", ") ||
        "Shopify could not create the license file.",
    );
  }
  const createdFile = result.files[0];
  if (!createdFile.id.startsWith("gid://shopify/GenericFile/")) {
    throw new Error("Shopify did not return a GenericFile ID for the license.");
  }
  return {
    fileId: createdFile.id,
    fileStatus: createdFile.fileStatus,
    url: createdFile.url || null,
  };
}
async function submitCustomerFieldsApplication(customerData) {
  const token = HELIUM_API_TOKEN.value();
  if (!token) {
    throw new Error("Helium API token is not configured.");
  }
  const response = await fetch(
    "https://app.customerfields.com/api/v2/customers",
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
        Accept: "application/json",
      },
      body: JSON.stringify({
        form_id: "K7tXr9",
        customer: customerData,
      }),
      signal: AbortSignal.timeout(30000),
    },
  );
  const responseText = await response.text();
  let responseData;
  try {
    responseData = JSON.parse(responseText);
  } catch (error) {
    throw new Error("Helium returned an invalid response.");
  }
  if (!response.ok) {
    throw new Error(
      responseData?.message ||
        responseData?.error ||
        `Helium request failed with status ${response.status}.`,
    );
  }
  return responseData;
}
function isValidLicenseFileBuffer(buffer, mimeType) {
  if (!Buffer.isBuffer(buffer) || buffer.length === 0) {
    return false;
  }
  if (mimeType === "application/pdf") {
    return buffer.subarray(0, 5).toString("ascii") === "%PDF-";
  }
  if (mimeType === "image/jpeg") {
    return buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff;
  }
  if (mimeType === "image/png") {
    return buffer
      .subarray(0, 8)
      .equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]));
  }
  return false;
}
exports.submitProStylistApplication = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET, HELIUM_API_TOKEN],
    timeoutSeconds: 120,
    memory: "1GiB",
  },
  async (request) => {
    let applicationRef = null;
    let attemptId = null;
    let heliumSubmissionStarted = false;
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in before submitting your application.",
        );
      }
      const uid = request.auth.uid;
      const db = admin.firestore();
      applicationRef = db.collection("proStylistApplications").doc(uid);
      const firebaseUser = await admin.auth().getUser(uid);
      const input = request.data || {};
      const email = normalizeEmail(input.email);
      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address.",
        );
      }
      if (firebaseUser.email && normalizeEmail(firebaseUser.email) !== email) {
        throw new HttpsError(
          "permission-denied",
          "The submitted email must match your signed-in account.",
        );
      }
      const firstName = String(input.firstName || "").trim();
      const lastName = String(input.lastName || "").trim();
      const phone = String(input.phone || "").trim();
      const address = String(input.address || "").trim();
      const city = String(input.city || "").trim();
      const state = String(input.state || "").trim();
      const zipcode = String(input.zipcode || "").trim();
      const country = String(input.country || "").trim();
      const licenseNumber = String(input.cosmetologyLicenseNumber || "").trim();
      const storagePath = String(input.licenseStoragePath || "").trim();
      if (
        firstName.length < 2 ||
        lastName.length < 2 ||
        !phone ||
        !address ||
        !city ||
        !state ||
        !zipcode ||
        !country ||
        !licenseNumber
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Please complete all required Pro Stylist application fields.",
        );
      }
      if (
        !storagePath.startsWith(`pro-stylist-applications/${uid}/license/`) ||
        storagePath.includes("..")
      ) {
        throw new HttpsError(
          "permission-denied",
          "The license file does not belong to your account.",
        );
      }
      attemptId = crypto.randomUUID();
      await db.runTransaction(async (transaction) => {
        const snapshot = await transaction.get(applicationRef);
        const emailQuery = db
          .collection("proStylistApplications")
          .where("email", "==", email)
          .limit(20);
        const emailSnapshot = await transaction.get(emailQuery);
        const duplicateApplication = emailSnapshot.docs.find((doc) => {
          if (doc.id === uid) {
            return false;
          }
          const status = doc.data()?.status;
          return [
            "processing",
            "submitting_to_helium",
            "submission_unknown",
            "pending",
            "approved",
          ].includes(status);
        });
        if (duplicateApplication) {
          throw new HttpsError(
            "already-exists",
            "An application already exists for this email address.",
          );
        }
        if (snapshot.exists) {
          const existingStatus = snapshot.data()?.status;
          if (existingStatus === "pending" || existingStatus === "approved") {
            throw new HttpsError(
              "already-exists",
              "Your Pro Stylist application has already been submitted.",
            );
          }
          if (
            existingStatus === "processing" ||
            existingStatus === "submitting_to_helium" ||
            existingStatus === "submission_unknown"
          ) {
            throw new HttpsError(
              "failed-precondition",
              "Your application is already being processed or needs review. Please contact Malia Extensions before trying again.",
            );
          }
        }
        transaction.set(
          applicationRef,
          {
            uid,
            email,
            firstName,
            lastName,
            status: "processing",
            attemptId,
            licenseStoragePath: storagePath,
            processingStartedAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true },
        );
      });
      const bucket = admin.storage().bucket();
      const licenseFile = bucket.file(storagePath);
      const [fileExists] = await licenseFile.exists();
      if (!fileExists) {
        throw new HttpsError(
          "not-found",
          "Your license upload could not be found. Please upload it again.",
        );
      }
      const [metadata] = await licenseFile.getMetadata();
      const mimeType = metadata.contentType || "";
      const fileSize = Number(metadata.size || 0);
      const allowedMimeTypes = ["application/pdf", "image/jpeg", "image/png"];
      if (!allowedMimeTypes.includes(mimeType)) {
        throw new HttpsError(
          "invalid-argument",
          "Your license must be a PDF, JPEG, or PNG file.",
        );
      }
      if (fileSize <= 0 || fileSize > 20 * 1024 * 1024) {
        throw new HttpsError(
          "invalid-argument",
          "Your license file must be smaller than 20 MB.",
        );
      }
      const [licenseBuffer] = await licenseFile.download();
      if (!isValidLicenseFileBuffer(licenseBuffer, mimeType)) {
        throw new HttpsError(
          "invalid-argument",
          "The uploaded license file is invalid. Please upload a valid PDF, JPEG, or PNG.",
        );
      }
      const shopifyFile = await uploadLicenseToShopify({
        uid,
        buffer: licenseBuffer,
        filename: storagePath.split("/").pop(),
        mimeType,
      });
      if (!shopifyFile?.fileId) {
        throw new Error("Shopify did not return a license file ID.");
      }
      await applicationRef.set(
        {
          shopifyLicenseFileId: shopifyFile.fileId,
          shopifyLicenseFileStatus: shopifyFile.fileStatus || null,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      const customerData = {
        email,
        first_name: firstName,
        last_name: lastName,
        phone,
        address1: address,
        city,
        province: state,
        zip: zipcode,
        country,
        cosmetology_license_number: licenseNumber,
        upload_cosmetology_license: shopifyFile.fileId,
      };
      await applicationRef.set(
        {
          status: "submitting_to_helium",
          heliumSubmissionStartedAt:
            admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      heliumSubmissionStarted = true;
      const heliumResponse =
        await submitCustomerFieldsApplication(customerData);
      await applicationRef.set(
        {
          status: "pending",
          heliumCustomerId:
            heliumResponse?.customer?.id || heliumResponse?.id || null,
          heliumState: heliumResponse?.state || null,
          submittedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          attemptId: admin.firestore.FieldValue.delete(),
        },
        { merge: true },
      );
      return {
        success: true,
        status: "pending",
        message:
          "Your Pro Stylist application has been submitted successfully.",
      };
    } catch (error) {
      if (applicationRef && attemptId) {
        try {
          await admin.firestore().runTransaction(async (transaction) => {
            const snapshot = await transaction.get(applicationRef);
            if (!snapshot.exists || snapshot.data()?.attemptId !== attemptId) {
              return;
            }
            transaction.set(
              applicationRef,
              {
                status: heliumSubmissionStarted
                  ? "submission_unknown"
                  : "failed",

                lastErrorCode: error.code || "unknown",

                updatedAt: admin.firestore.FieldValue.serverTimestamp(),
              },
              { merge: true },
            );
          });
        } catch (saveError) {}
      }
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "internal",
        heliumSubmissionStarted
          ? "We could not confirm the application submission. Please contact Malia Extensions before submitting again."
          : "Unable to submit your Pro Stylist application. Please try again.",
      );
    }
  },
);
exports.verifyOtpEmail = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET, OTP_HASH_SECRET],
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
          "Please provide a valid email and six-digit OTP.",
        );
      }
      otpRef = db.collection("otps").doc(getEmailDocumentId(email));
      const candidateHash = createOtpHash(email, userOtp);
      verificationId = crypto.randomUUID();
      const result = await db.runTransaction(async (tx) => {
        const snapshot = await tx.get(otpRef);
        if (!snapshot.exists) {
          return { error: "missing" };
        }
        const data = snapshot.data();
        const now = Date.now();
        const hasShopifyCustomer = !!data.shopifyCustomer?.id;
        const hasApprovedApplication =
          typeof data.approvedProStylistApplicationId === "string" &&
          data.approvedProStylistApplicationId.length > 0;
        if (
          !data ||
          !data.otpHash ||
          (!hasShopifyCustomer && !hasApprovedApplication)
        ) {
          tx.delete(otpRef);
          return { error: "invalid" };
        }
        if (Number(data.expiry) <= now) {
          tx.delete(otpRef);
          return { error: "expired" };
        }
        if (data.status === "verifying" && Number(data.lockUntil || 0) > now) {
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
          tx.update(otpRef, {
            attempts: nextAttempts,
          });
          return { error: "wrong" };
        }
        tx.update(otpRef, {
          status: "verifying",
          verificationId,
          lockUntil: now + 90 * 1000,
        });
        return {
          success: true,
          shopifyCustomer: data.shopifyCustomer || null,
          approvedProStylistApplicationId:
            data.approvedProStylistApplicationId || null,
        };
      });
      const errors = {
        missing: ["not-found", "OTP not found. Please request a new OTP."],
        invalid: [
          "failed-precondition",
          "Invalid verification data. Please request a new OTP.",
        ],
        expired: [
          "deadline-exceeded",
          "Your OTP has expired. Please request a new OTP.",
        ],
        busy: [
          "already-exists",
          "Your OTP is already being verified. Please wait.",
        ],
        wrong: ["permission-denied", "Invalid OTP. Please try again."],
        limit: [
          "resource-exhausted",
          "Too many incorrect attempts. Please request a new OTP.",
        ],
      };
      if (result.error) {
        const [code, message] = errors[result.error];
        throw new HttpsError(code, message);
      }
      let customer = null;
      if (result.shopifyCustomer?.id) {
        customer = await findShopifyCustomerByEmail(email);
        if (!customer || customer.id !== result.shopifyCustomer.id) {
          throw new HttpsError(
            "permission-denied",
            "Your Shopify customer account could not be verified. Please request a new OTP.",
          );
        }
      }
      let approvedApplication = null;
      if (result.approvedProStylistApplicationId) {
        approvedApplication = await findApprovedProStylistApplication(email);
        if (
          !approvedApplication ||
          approvedApplication.id !== result.approvedProStylistApplicationId
        ) {
          throw new HttpsError(
            "permission-denied",
            "Your Pro Stylist application is no longer approved. Please request a new OTP after your application is approved.",
          );
        }
      }
      if (!customer && !approvedApplication) {
        throw new HttpsError(
          "permission-denied",
          "Your account is not eligible for login.",
        );
      }
      const firebaseUser = await getOrCreateFirebaseUser(email);
      const customToken = await admin
        .auth()
        .createCustomToken(firebaseUser.uid);
      await db.runTransaction(async (tx) => {
        const snapshot = await tx.get(otpRef);

        if (
          !snapshot.exists ||
          snapshot.data().verificationId !== verificationId ||
          snapshot.data().status !== "verifying"
        ) {
          throw new HttpsError(
            "failed-precondition",
            "OTP verification expired. Please request a new OTP.",
          );
        }

        tx.delete(otpRef);
      });
      return {
        success: true,
        customToken,
        firebaseUid: firebaseUser.uid,
        email: firebaseUser.email,
        customer: customer || null,
        isProStylist: approvedApplication != null,
      };
    } catch (error) {
      if (otpRef && verificationId) {
        try {
          await db.runTransaction(async (tx) => {
            const snapshot = await tx.get(otpRef);
            if (
              snapshot.exists &&
              snapshot.data().verificationId === verificationId &&
              snapshot.data().status === "verifying"
            ) {
              tx.update(otpRef, {
                status: "pending",
                verificationId: admin.firestore.FieldValue.delete(),
                lockUntil: admin.firestore.FieldValue.delete(),
              });
            }
          });
        } catch (cleanupError) {
          console.error(
            "[verifyOtpEmail] Failed to release OTP verification lock:",
            cleanupError
          );
        }
      }
      if (error instanceof HttpsError) {
        throw error;
      }
      console.error("[verifyOtpEmail] Verification failed:", error);
      throw new HttpsError(
        "internal",
        "Unable to verify OTP. Please try again."
      );
    }
  },
);
exports.getProStylistAccess = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError("unauthenticated", "Please sign in first.");
      }
      const email = normalizeEmail(request.auth.token.email);
      if (!isValidEmail(email)) {
        throw new HttpsError(
          "failed-precondition",
          "Your account does not have a valid email address.",
        );
      }
      if (request.auth.token.email_verified !== true) {
        return {
          success: true,
          isProStylist: false,
          status: "email_not_verified",
        };
      }
      const application = await findProStylistApplicationByEmail(email);
      if (!application) {
        return {
          success: true,
          isProStylist: false,
          status: "not_applied",
        };
      }
      const approved = application.status === "approved";
      return {
        success: true,
        isProStylist: approved,
        status: application.status || "unknown",
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError("internal", "Unable to verify Pro Stylist access.");
    }
  },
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
      throw new HttpsError("internal", "Unable to fetch countries.");
    }
  },
);
exports.getStatesByCountry = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
  },
  async (request) => {
    try {
      const countryCode = request.data?.countryCode;
      if (!countryCode || typeof countryCode !== "string") {
        throw new HttpsError("invalid-argument", "Country code is required.");
      }
      const states = State.getStatesOfCountry(countryCode.toUpperCase());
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
      throw new HttpsError("internal", "Unable to fetch states.");
    }
  },
);
exports.setCustomerDefaultAddress = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to update your default address.",
        );
      }
      const uid = request.auth.uid;
      const addressId = String(request.data?.addressId || "").trim();
      if (!addressId.startsWith("gid://shopify/MailingAddress/")) {
        throw new HttpsError(
          "invalid-argument",
          "A valid Shopify address ID is required.",
        );
      }
      const customer = await getAuthenticatedShopifyCustomer(uid);
      const addressData = await callShopifyGraphQL(
        `
              query GetCustomerAddressesForDefault($id: ID!) {
                customer(id: $id) {
                  addressesV2(first: 250) {
                    edges {
                      node {
                        id
                        firstName
                        lastName
                        company
                        address1
                        address2
                        city
                        provinceCode
                        countryCodeV2
                        zip
                        phone
                      }
                    }
                  }
                }
              }
            `,
        {
          id: customer.id,
        },
      );
      const customerAddresses = addressData?.customer?.addressesV2?.edges || [];
      const selectedAddress = customerAddresses
        .map((edge) => edge.node)
        .find((address) => address.id === addressId);
      if (!selectedAddress) {
        throw new HttpsError(
          "not-found",
          "This address was not found in your account.",
        );
      }
      const addressInput = {
        firstName: selectedAddress.firstName,
        lastName: selectedAddress.lastName,
        company: selectedAddress.company,
        address1: selectedAddress.address1,
        address2: selectedAddress.address2,
        city: selectedAddress.city,
        provinceCode: selectedAddress.provinceCode,
        countryCode: selectedAddress.countryCodeV2,
        zip: selectedAddress.zip,
        phone: selectedAddress.phone,
      };
      Object.keys(addressInput).forEach((key) => {
        if (
          addressInput[key] === null ||
          addressInput[key] === undefined ||
          addressInput[key] === ""
        ) {
          delete addressInput[key];
        }
      });

      const data = await callShopifyGraphQL(
        `
              mutation SetCustomerDefaultAddress(
                $customerId: ID!,
                $addressId: ID!,
                $address: MailingAddressInput!,
                $setAsDefault: Boolean
              ) {
                customerAddressUpdate(
                  customerId: $customerId,
                  addressId: $addressId,
                  address: $address,
                  setAsDefault: $setAsDefault
                ) {
                  address {
                    id
                  }
                  userErrors {
                    field
                    message
                  }
                }
              }
            `,
        {
          customerId: customer.id,
          addressId,
          address: addressInput,
          setAsDefault: true,
        },
      );
      const result = data?.customerAddressUpdate;
      if (result?.userErrors?.length) {
        throw new HttpsError(
          "failed-precondition",
          result.userErrors.map((error) => error.message).join(", "),
        );
      }
      if (result?.address?.id !== addressId) {
        throw new HttpsError(
          "internal",
          "Shopify did not confirm the default address update.",
        );
      }
      return {
        success: true,
        addressId: result.address.id,
        message: "Default address updated successfully.",
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError(
        "internal",
        "Unable to update your default address.",
      );
    }
  },
);
exports.deleteCustomerAddress = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [SHOPIFY_CLIENT_ID, SHOPIFY_CLIENT_SECRET],
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to delete an address.",
        );
      }
      const uid = request.auth.uid;
      const addressId = String(request.data?.addressId || "").trim();
      if (!addressId.startsWith("gid://shopify/MailingAddress/")) {
        throw new HttpsError(
          "invalid-argument",
          "A valid Shopify address ID is required.",
        );
      }
      const customer = await getAuthenticatedShopifyCustomer(uid);
      const addressData = await callShopifyGraphQL(
        `
              query VerifyCustomerAddressForDelete($id: ID!) {
                customer(id: $id) {
                  addressesV2(first: 250) {
                    edges {
                      node {
                        id
                      }
                    }
                  }
                }
              }
            `,
        {
          id: customer.id,
        },
      );
      const customerAddresses = addressData?.customer?.addressesV2?.edges || [];
      const addressBelongsToCustomer = customerAddresses.some(
        (edge) => edge.node.id === addressId,
      );
      if (!addressBelongsToCustomer) {
        throw new HttpsError(
          "not-found",
          "This address was not found in your account.",
        );
      }
      const data = await callShopifyGraphQL(
        `
              mutation DeleteCustomerAddress(
                $customerId: ID!,
                $addressId: ID!
              ) {
                customerAddressDelete(
                  customerId: $customerId,
                  addressId: $addressId
                ) {
                  deletedAddressId
                  userErrors {
                    field
                    message
                  }
                }
              }
            `,
        {
          customerId: customer.id,
          addressId,
        },
      );
      const result = data?.customerAddressDelete;
      if (result?.userErrors?.length) {
        throw new HttpsError(
          "failed-precondition",
          result.userErrors.map((error) => error.message).join(", "),
        );
      }
      if (result?.deletedAddressId !== addressId) {
        throw new HttpsError(
          "internal",
          "Shopify did not confirm the address deletion.",
        );
      }
      return {
        success: true,
        deletedAddressId: result.deletedAddressId,
        message: "Address deleted successfully.",
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }
      throw new HttpsError("internal", "Unable to delete your address.");
    }
  },
);