
const { v2: cloudinary } = require("cloudinary");
const { defineSecret } = require("firebase-functions/params");

const cloudinaryCloudName = defineSecret("CLOUDINARY_CLOUD_NAME");
const cloudinaryApiKey = defineSecret("CLOUDINARY_API_KEY");
const cloudinaryApiSecret = defineSecret("CLOUDINARY_API_SECRET");

// Configure Cloudinary using Firebase secrets.
function configureCloudinary() {
  const cloudName = cloudinaryCloudName.value();
  const apiKey = cloudinaryApiKey.value();
  const apiSecret = cloudinaryApiSecret.value();

  if (!cloudName || !apiKey || !apiSecret) {
    throw new Error("Cloudinary credentials are missing.");
  }

  cloudinary.config({
    cloud_name: cloudName,
    api_key: apiKey,
    api_secret: apiSecret,
    secure: true,
  });

  return cloudinary;
}

// Secrets required by Cloudinary-related Firebase functions.
function getCloudinarySecrets() {
  return [
    cloudinaryCloudName,
    cloudinaryApiKey,
    cloudinaryApiSecret,
  ];
}

// Generate authenticated HLS video URLs.
// Existing Kajabi lesson playback remains unchanged.
function getHlsUrl(publicId) {
  const client = configureCloudinary();

  return client.url(publicId, {
    resource_type: "video",
    type: "authenticated",
    streaming_profile: "full_hd",
    format: "m3u8",
    secure: true,
    sign_url: true,
  });
}

// Upload or replace the authenticated user's profile image.
async function uploadProfileImage(uid, mimeType, base64Data) {
  if (!uid || !base64Data) {
    throw new Error("User ID and image data are required.");
  }

  const allowedMimeTypes = [
    "image/jpeg",
    "image/png",
    "image/webp",
  ];

  if (!allowedMimeTypes.includes(mimeType)) {
    throw new Error("Unsupported profile image format.");
  }

  const client = configureCloudinary();

  // Public ID is generated from the authenticated Firebase UID.
  const publicId = `malia/profile-photos/${uid}`;

  const dataUri = `data:${mimeType};base64,${base64Data}`;

  const result = await client.uploader.upload(dataUri, {
    resource_type: "image",
    public_id: publicId,
    overwrite: true,
    invalidate: true,
    transformation: [
      {
        width: 1000,
        height: 1000,
        crop: "limit",
        quality: "auto",
        fetch_format: "auto",
      },
    ],
  });

  if (!result.secure_url || !result.public_id) {
    throw new Error("Cloudinary did not return the uploaded image.");
  }

  return {
    secureUrl: result.secure_url,
    publicId: result.public_id,
  };
}

// Delete the authenticated user's profile image.
async function deleteProfileImage(uid) {
  if (!uid) {
    throw new Error("User ID is required.");
  }

  const client = configureCloudinary();
  const publicId = `malia/profile-photos/${uid}`;

  return client.uploader.destroy(publicId, {
    resource_type: "image",
    invalidate: true,
  });
}

module.exports = {
  configureCloudinary,
  getCloudinarySecrets,
  getHlsUrl,
  uploadProfileImage,
  deleteProfileImage,
};
