
const { v2: cloudinary } = require("cloudinary");
const { defineSecret } = require("firebase-functions/params");

const cloudinaryCloudName = defineSecret("CLOUDINARY_CLOUD_NAME");
const cloudinaryApiKey = defineSecret("CLOUDINARY_API_KEY");
const cloudinaryApiSecret = defineSecret("CLOUDINARY_API_SECRET");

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

function getCloudinarySecrets() {
  return [
    cloudinaryCloudName,
    cloudinaryApiKey,
    cloudinaryApiSecret,
  ];
}

function getHlsUrl(publicId) {
  const client = configureCloudinary();

  return client.url(publicId, {
    resource_type: "video",
    streaming_profile: "full_hd",
    format: "m3u8",
    secure: true,
  });
}

module.exports = {
  configureCloudinary,
  getCloudinarySecrets,
  getHlsUrl,
};
