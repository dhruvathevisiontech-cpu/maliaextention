const fs = require("fs");
const { v2: cloudinary } = require("cloudinary");

const videoPath =
  "/Users/thevisiontech/Downloads/d32c07-07f0-6e01-833-aaf1b8104f_freestyle-it-video-7-1080.mp4";

const publicId = "malia-courses/freestyle-share-placements";

cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
  secure: true,
});

async function uploadVideo() {
  if (!fs.existsSync(videoPath)) {
    throw new Error("Compressed video file not found.");
  }

  const stats = fs.statSync(videoPath);

  if (stats.size > 100 * 1024 * 1024) {
    throw new Error("Video exceeds the Cloudinary account limit.");
  }

  if (
    !process.env.CLOUDINARY_CLOUD_NAME ||
    !process.env.CLOUDINARY_API_KEY ||
    !process.env.CLOUDINARY_API_SECRET
  ) {
    throw new Error("Cloudinary credentials are missing.");
  }

  console.log("Starting compressed video upload...");
  console.log("File size:", (stats.size / 1024 / 1024).toFixed(2), "MB");

  return new Promise((resolve, reject) => {
    let completed = false;

    const uploadStream = cloudinary.uploader.upload_chunked_stream(
      {
        resource_type: "video",
        type: "authenticated",
        chunk_size: 10000000,
        public_id: publicId,
        overwrite: false,
        tags: ["malia", "kajabi-migration"],
        eager: [
          {
            streaming_profile: "full_hd",
            format: "m3u8",
          },
        ],
        eager_async: true,
      },
      (error, result) => {
        if (error) {
          if (!completed) {
            completed = true;
            reject(error);
          }
          return;
        }

        if (result?.done === false) {
          console.log("Upload chunk received...");
          return;
        }

        if (result?.done === true && result?.asset_id) {
          completed = true;
          resolve(result);
        }
      }
    );

    uploadStream.on("error", (error) => {
      if (!completed) {
        completed = true;
        reject(error);
      }
    });

    fs.createReadStream(videoPath).pipe(uploadStream);
  });
}

async function main() {
  try {
    const result = await uploadVideo();
    console.log("\nUPLOAD SUCCESSFUL");
    console.log("Public ID:", result.public_id);
    console.log("Asset ID:", result.asset_id);
    console.log("Format:", result.format);
    console.log("Size:", result.bytes);
    console.log("Delivery type:", result.type);
    console.log("HLS processing:", "Requested asynchronously");
  } catch (error) {
    console.error("\nUPLOAD FAILED:", error?.message || error);
    process.exitCode = 1;
  }
}

main();
