const { onCall, HttpsError } = require("firebase-functions/v2/https");
const {
  getCloudinarySecrets,
  getHlsUrl,
} = require("./cloudinaryService");
// Kajabi lesson ID → Cloudinary authenticated video public ID.
const lessonVideoMap = {
  "2199983181": "malia-courses/freestyle-welcome",
  "2199984967": "malia-courses/freestyle-installation",
  "2199984970": "malia-courses/freestyle-placement",
  "2199985019": "malia-courses/freestyle-tape-weft-details",
  "2199985026": "malia-courses/freestyle-removing-tape-weft",
  "2199985045": "malia-courses/freestyle-removing-replacing-tape",
  "2199985047": "malia-courses/freestyle-share-placements",
  "2199985060": "malia-courses/introduction-test",
  "2199985072": "malia-courses/base-selection",
  "2199985074": "malia-courses/prepping-hair",
  "2199985078": "malia-courses/application-saturation",
  "2199985093": "malia-courses/results-demonstrations",
  "2199985110": "malia-courses/design-placement",
  "2199985111": "malia-courses/longevity-education",
  "2199985112": "malia-courses/alexandreas-pricing",
};

// Three Types of Application contains four sequential video segments.
const lessonVideoPartsMap = {
  "2199985081": [
    "malia-courses/design-placement-part1",
    "malia-courses/design-placement-part2",
    "malia-courses/design-placement-part3",
    "malia-courses/design-placement-part4",
  ],
};

exports.getTestLessonVideoUrl = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
    secrets: getCloudinarySecrets(),
  },
  async (request) => {
    try {
      // No Firebase login or Kajabi enrollment required.
      // Only lessons mapped to uploaded Cloudinary videos
      // can request playback URLs.

      // 3. Validate the requested Kajabi lesson.
      const lessonId = String(
        request.data?.lessonId || ""
      ).trim();

      if (!lessonId) {
        throw new HttpsError(
          "invalid-argument",
          "A Kajabi lesson ID is required."
        );
      }

      const videoParts = lessonVideoPartsMap[lessonId];
      const cloudinaryPublicId = lessonVideoMap[lessonId];

      if (!videoParts && !cloudinaryPublicId) {
        throw new HttpsError(
          "not-found",
          "No video has been uploaded for this lesson yet."
        );
      }

      // Generate Cloudinary authenticated HLS URLs.
     if (videoParts) {
        const videoUrls = videoParts.map((publicId) =>
          getHlsUrl(publicId)
        );

        return {
          success: true,
          lessonId,
          videoUrls,
        };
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
