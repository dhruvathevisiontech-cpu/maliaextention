
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");

const {
  getCloudinarySecrets,
  getHlsUrl,
  uploadProfileImage,
  deleteProfileImage,
} = require("./cloudinaryService");

const db = admin.firestore();

// Existing Kajabi lesson video functionality.
exports.getTestLessonVideoUrl = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: getCloudinarySecrets(),
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "You must be signed in to watch lesson videos."
        );
      }

      const lessonId = String(
        request.data?.lessonId || ""
      ).trim();

      if (!lessonId) {
        throw new HttpsError(
          "invalid-argument",
          "A Kajabi lesson ID is required."
        );
      }

      const lessonDoc = await db
        .collection("kajabiLessonVideos")
        .doc(lessonId)
        .get();

      if (!lessonDoc.exists) {
        throw new HttpsError(
          "not-found",
          "No video has been uploaded for this lesson yet."
        );
      }

      const lessonData = lessonDoc.data();

      if (Array.isArray(lessonData.videoParts)) {
        const videoParts = lessonData.videoParts;

        if (
          videoParts.length === 0 ||
          !videoParts.every(
            (part) =>
              typeof part === "string" &&
              part.trim().length > 0
          )
        ) {
          throw new HttpsError(
            "failed-precondition",
            "The lesson video segments are incorrectly configured."
          );
        }

        const videoUrls = videoParts.map((publicId) =>
          getHlsUrl(publicId)
        );

        return {
          success: true,
          lessonId,
          videoUrls,
        };
      }

      const cloudinaryPublicId = lessonData.publicId;

      if (
        typeof cloudinaryPublicId !== "string" ||
        !cloudinaryPublicId.trim()
      ) {
        throw new HttpsError(
          "failed-precondition",
          "The lesson video mapping is incorrectly configured."
        );
      }

      const videoUrl = getHlsUrl(cloudinaryPublicId);

      return {
        success: true,
        lessonId,
        videoUrl,
      };
    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error("LESSON VIDEO URL ERROR:", error);

      throw new HttpsError(
        "internal",
        "Unable to generate the lesson video URL."
      );
    }
  }
);

// Upload or replace the signed-in user's profile photo.
exports.uploadProfilePhoto = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: getCloudinarySecrets(),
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

      // Verify actual image signature.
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

      const uploaded = await uploadProfileImage(
        uid,
        mimeType,
        base64Data
      );

      await db
        .collection("users")
        .doc(uid)
        .collection("profile")
        .doc("details")
        .set(
          {
            profilePhotoUrl: uploaded.secureUrl,
            profilePhotoPublicId: uploaded.publicId,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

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

// Remove the signed-in user's profile photo.
exports.deleteProfilePhoto = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: getCloudinarySecrets(),
  },
  async (request) => {
    try {
      if (!request.auth) {
        throw new HttpsError(
          "unauthenticated",
          "Please sign in to remove your profile photo."
        );
      }

      const uid = request.auth.uid;

      await deleteProfileImage(uid);

      await db
        .collection("users")
        .doc(uid)
        .collection("profile")
        .doc("details")
        .set(
          {
            profilePhotoUrl: admin.firestore.FieldValue.delete(),
            profilePhotoPublicId: admin.firestore.FieldValue.delete(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          },
          { merge: true }
        );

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
