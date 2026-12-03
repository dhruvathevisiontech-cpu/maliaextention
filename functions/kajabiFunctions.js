const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const { kajabiGet } = require("./kajabiService");
const kajabiClientId = defineSecret("KAJABI_CLIENT_ID");
const kajabiClientSecret = defineSecret("KAJABI_CLIENT_SECRET");
const kajabiOptions = {
  region: "us-central1",
  secrets: [kajabiClientId, kajabiClientSecret],
};
async function fetchAllPages(endpoint, extraParams = {}) {
  const allItems = [];
  const seenIds = new Set();
  const maxPages = 50;
  for (let page = 1; page <= maxPages; page++) {
    const result = await kajabiGet(endpoint, {
      ...extraParams,
      "page[number]": page,
      "page[size]": 100,
    });
    const items = Array.isArray(result.data) ? result.data : [];
    if (items.length === 0) break;
    let newItems = 0;
    for (const item of items) {
      if (!item.id || seenIds.has(String(item.id))) continue;
      seenIds.add(String(item.id));
      allItems.push(item);
      newItems++;
    }
    if (newItems === 0) break;
    const totalPages = Number(result.meta?.total_pages);
    if (totalPages && page >= totalPages) break;
  }
  return allItems;
}
async function fetchSingle(endpoint, id) {
  try {
    const result = await kajabiGet(`${endpoint}/${id}`);
    return result.data || null;
  } catch (error) {
    console.error(`KAJABI ${endpoint.toUpperCase()} ${id} ERROR:`, {
      status: error.response?.status,
      message: error.response?.data || error.message,
    });
    return null;
  }
}
function normalizeCourse(course) {
  if (!course || !course.id) return null;
  return {
    ...course,
    id: String(course.id),
    type: course.type || "courses",
  };
}
exports.testKajabiConnection = onCall(
  kajabiOptions,
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "Please sign in first."
      );
    }
    try {
      const result = await kajabiGet("me");
      return {
        success: true,
        message: "Kajabi API connected successfully.",
        user: result.data,
      };
    } catch (error) {
      console.error(
        "KAJABI CONNECTION ERROR:",
        error.response?.data || error.message
      );
      throw new HttpsError(
        "internal",
        "Unable to connect to Kajabi."
      );
    }
  }
);
exports.getKajabiCourses = onCall(
  kajabiOptions,
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "Please log in first."
      );
    }
    try {
      const courses = await fetchAllPages("courses");
      const products = await fetchAllPages("products");
      const offers = await fetchAllPages("offers", {
        include: "products",
      });
      const discoveredProducts = new Map();
      for (const product of products) {
        if (product.id) {
          discoveredProducts.set(String(product.id), product);
        }
      }
      for (const offer of offers) {
        const included = Array.isArray(offer.included)
          ? offer.included
          : [];
        for (const item of included) {
          if (item.type === "products" && item.id) {
            discoveredProducts.set(String(item.id), item);
          }
        }
      }
      for (const offer of offers) {
        const offerDetail = await fetchSingle("offers", offer.id);
        if (!offerDetail) continue;
        const included = Array.isArray(offerDetail.included)
          ? offerDetail.included
          : [];
        for (const item of included) {
          if (item.type === "products" && item.id) {
            discoveredProducts.set(String(item.id), item);
          }
        }
        const relatedProducts = offerDetail.relationships?.products?.data || [];
        for (const relatedProduct of relatedProducts) {
          if (
            relatedProduct.type === "products" &&
            relatedProduct.id &&
            !discoveredProducts.has(String(relatedProduct.id))
          ) {
            const productDetail = await fetchSingle(
              "products",
              relatedProduct.id
            );

            if (productDetail) {
              discoveredProducts.set(
                String(productDetail.id),
                productDetail
              );
            }
          }
        }
      }
      const courseProductIds = [];
      for (const product of discoveredProducts.values()) {
        const attributes = product.attributes || {};
        const productType = String(
          attributes.product_type_name || ""
        ).toLowerCase();
        if (productType === "course") {
          courseProductIds.push(String(product.id));
        }
      }
      const courseMap = new Map();
      for (const course of courses) {
        const normalized = normalizeCourse(course);
        if (normalized) {
          courseMap.set(normalized.id, normalized);
        }
      }
      for (const courseId of courseProductIds) {
        if (courseMap.has(courseId)) continue;
        const course = await fetchSingle("courses", courseId);
        const normalized = normalizeCourse(course);
        if (normalized) {
          courseMap.set(normalized.id, normalized);
        }
      }
      const allCourses = Array.from(courseMap.values());
      return {
        success: true,
        courses: allCourses,
        pagination: {
          total: allCourses.length,
        },
      };
    } catch (error) {
      throw new HttpsError(
        "internal",
        "Unable to fetch Kajabi courses."
      );
    }
  }
);

exports.getKajabiCourseDetails = onCall(
  kajabiOptions,
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "Please log in first."
      );
    }

    const courseId = String(
      request.data?.courseId || ""
    ).trim();

    if (!courseId) {
      throw new HttpsError(
        "invalid-argument",
        "Course ID is required."
      );
    }

    try {
      console.log(
        "========== KAJABI COURSE DETAILS START =========="
      );

      console.log("COURSE ID:", courseId);

      const result = await kajabiGet(
        `courses/${encodeURIComponent(courseId)}`,
        {
          include: "modules,lessons,lessons.media",
        }
      );

      const course = result.data;

      if (!course) {
        throw new HttpsError(
          "not-found",
          "Course not found."
        );
      }

      const included = Array.isArray(result.included)
        ? result.included
        : [];

      // Create lookup for all included resources.
      const resourceMap = new Map();

      for (const item of included) {
        if (item.id && item.type) {
          resourceMap.set(
            `${item.type}:${item.id}`,
            item
          );
        }
      }

      // Find all lessons.
      const lessons = included.filter(
        (item) => item.type === "lessons"
      );

      // Resolve relationships for each lesson.
      const resolvedLessons = lessons.map((lesson) => {
        const relationships =
          lesson.relationships || {};

        const resolvedRelationships = {};

        for (const [name, relationship] of
          Object.entries(relationships)) {

          const relationshipData =
            relationship?.data;

          if (!relationshipData) continue;

          const relatedItems = Array.isArray(
            relationshipData
          )
            ? relationshipData
            : [relationshipData];

          resolvedRelationships[name] =
            relatedItems.map((related) => {
              const resource = resourceMap.get(
                `${related.type}:${related.id}`
              );

              return resource || {
                id: related.id,
                type: related.type,
                notIncluded: true,
              };
            });
        }

        const mediaResource =
          resolvedRelationships.media?.[0];

        const durationInMinutes =
          mediaResource?.attributes?.duration_in_minutes ?? null;

        return {
          id: lesson.id,
          type: lesson.type,
          attributes: lesson.attributes || {},
          relationships,
          resolvedRelationships,
          durationInMinutes,
        };
      });
      // TEMPORARY DIAGNOSTIC: inspect one individual Kajabi media resource
      const mediaDetailCheck = await fetchSingle(
        "media",
        "2181723506"
      );

      console.log(
        "========== INDIVIDUAL KAJABI MEDIA ENDPOINT =========="
      );

      console.log(
        JSON.stringify(mediaDetailCheck, null, 2)
      );

      // Identify every resource type returned by Kajabi.
      const resourceTypes = [
        ...new Set(
          included.map((item) => item.type)
        ),
      ];

      console.log(
        "KAJABI RESOURCE TYPES:",
        JSON.stringify(resourceTypes)
      );

      console.log(
        "KAJABI COURSE ATTRIBUTES:",
        JSON.stringify(course.attributes || {})
      );

      console.log(
        "========== KAJABI LESSONS =========="
      );

      for (const lesson of resolvedLessons) {
        console.log(
          "LESSON:",
          JSON.stringify(lesson)
        );
      }

      console.log(
        "========== KAJABI INCLUDED RESOURCES =========="
      );

      for (const item of included) {
        console.log(
          "RESOURCE:",
          JSON.stringify({
            id: item.id,
            type: item.type,
            attributes: item.attributes,
            relationships: item.relationships,
          })
        );
      }

      console.log(
        "========== KAJABI COURSE DETAILS END =========="
      );

      return {
        success: true,
        course,
        included,
        resourceTypes,
        resolvedLessons,
      };

    } catch (error) {
      if (error instanceof HttpsError) {
        throw error;
      }

      console.error(
        "KAJABI COURSE DETAILS ERROR:",
        error.response?.data || error.message
      );

      if (error.response?.status === 404) {
        throw new HttpsError(
          "not-found",
          "This course could not be found."
        );
      }

      if (error.response?.status === 403) {
        throw new HttpsError(
          "permission-denied",
          "You do not have permission to access this course."
        );
      }

      throw new HttpsError(
        "internal",
        "Unable to fetch Kajabi course details."
      );
    }
  }
);
