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
const SHOPIFY_STORE_DOMAIN = "7b4ae8-00.myshopify.com";
const SHOPIFY_API_VERSION = "2026-10";
const SHOPIFY_TOKEN_URL =`https://${SHOPIFY_STORE_DOMAIN}/admin/oauth/access_token`;
const SHOPIFY_GRAPHQL_URL =`https://${SHOPIFY_STORE_DOMAIN}/admin/api/${SHOPIFY_API_VERSION}/graphql.json`;
const kajabiFunctions = require("./kajabiFunctions");
exports.testKajabiConnection = kajabiFunctions.testKajabiConnection;
exports.getKajabiCourses = kajabiFunctions.getKajabiCourses;
exports.getKajabiCourseDetails =kajabiFunctions.getKajabiCourseDetails;
let cachedShopifyToken = null;
let shopifyTokenExpiry = 0;
let tokenRequestInProgress = null;
function normalizeEmail(email) {
  return String(email || "").trim().toLowerCase();
}
function isValidEmail(email) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}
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
exports.sendOtpEmail = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: [
      GMAIL_EMAIL,
      GMAIL_PASSWORD,
      SHOPIFY_CLIENT_ID,
      SHOPIFY_CLIENT_SECRET,
    ],
  },
  async (request) => {
    let otpRef;
    try {
      const email = normalizeEmail(request.data?.email);

      if (!isValidEmail(email)) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email address."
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
      const expiry = Date.now() + 5 * 60 * 1000;
      otpRef = admin.firestore()
        .collection("otps")
        .doc(email);
      await otpRef.set({
        otp,
        expiry,
        attempts: 0,
        email,
        shopifyCustomer: customer,
        createdAt:
          admin.firestore.FieldValue.serverTimestamp(),
      });

      const senderEmail = GMAIL_EMAIL.value();
      const senderPassword = GMAIL_PASSWORD.value();

      if (!senderEmail || !senderPassword) {
        throw new Error(
          "Gmail credentials are missing."
        );
      }

      const transporter = nodemailer.createTransport({
        service: "gmail",
        auth: {
          user: senderEmail,
          pass: senderPassword,
        },
      });

      const mailInfo = await transporter.sendMail({
        from: `"Malia Extensions" <${senderEmail}>`,
        to: email,
        subject:
          "Your Malia Extensions Verification Code",
        html: `
          <div style="font-family:Arial,sans-serif;background:#f4f6f8;padding:20px;">
            <div style="max-width:500px;margin:auto;background:#ffffff;
              padding:25px;border-radius:10px;text-align:center;">

              <h2 style="color:#222;">Malia Extensions</h2>

              <p style="font-size:14px;color:#555;">
                Use the following verification code to continue signing in
                to your Malia Extensions account.
              </p>

              <div style="font-size:28px;font-weight:bold;letter-spacing:5px;
                background:#f0f0f0;padding:12px;border-radius:8px;
                margin:20px 0;display:inline-block;">
                ${otp}
              </div>

              <p style="font-size:12px;color:#888;">
                This verification code is valid for 5 minutes.
                Do not share it with anyone.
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



      if (otpRef) {
        try {
          await otpRef.delete();
        } catch (deleteError) {

        }
      }

      if (error instanceof HttpsError) {
        throw error;
      }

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
  },
  async (request) => {
    try {
      const email = normalizeEmail(request.data?.email);
      const userOtp = String(
        request.data?.otp || ""
      ).trim();

      if (
        !isValidEmail(email) ||
        !/^\d{6}$/.test(userOtp)
      ) {
        throw new HttpsError(
          "invalid-argument",
          "Please provide a valid email and six-digit OTP."
        );
      }

      const otpRef = admin.firestore()
        .collection("otps")
        .doc(email);

      const doc = await otpRef.get();

      if (!doc.exists) {
        throw new HttpsError(
          "not-found",
          "OTP not found. Please request a new OTP."
        );
      }

      const data = doc.data();

      if (
        !data ||
        !data.otp ||
        !data.expiry ||
        !data.shopifyCustomer
      ) {
        throw new HttpsError(
          "failed-precondition",
          "Invalid login verification data. Please request a new OTP."
        );
      }

      if (Date.now() > data.expiry) {
        await otpRef.delete();

        throw new HttpsError(
          "deadline-exceeded",
          "Your OTP has expired. Please request a new OTP."
        );
      }

      const attempts = Number(data.attempts || 0);

      if (attempts >= 5) {
        await otpRef.delete();

        throw new HttpsError(
          "resource-exhausted",
          "Too many incorrect attempts. Please request a new OTP."
        );
      }

      if (String(data.otp) !== userOtp) {
        const newAttempts = attempts + 1;

        if (newAttempts >= 5) {
          await otpRef.delete();

          throw new HttpsError(
            "resource-exhausted",
            "Too many incorrect attempts. Please request a new OTP."
          );
        }

        await otpRef.update({
          attempts: newAttempts,
        });

        throw new HttpsError(
          "permission-denied",
          "Invalid OTP. Please try again."
        );
      }


      const customer =
        await findShopifyCustomerByEmail(email);

      if (
        !customer ||
        customer.id !== data.shopifyCustomer.id
      ) {
        await otpRef.delete();

        throw new HttpsError(
          "permission-denied",
          "Your Malia Extensions customer account could not be verified. Please try again."
        );
      }

      const firebaseUser =
        await getOrCreateFirebaseUser(email);

      const customToken =
        await admin.auth().createCustomToken(
          firebaseUser.uid
        );

      await otpRef.delete();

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
