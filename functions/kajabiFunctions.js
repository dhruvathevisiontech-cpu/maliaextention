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

const KAJABI_SITE_ID = "2148832193";

function normalizeEmail(email) {
  return String(email || "").trim().toLowerCase();
}

async function findKajabiCustomerByEmail(email) {
  const normalizedEmail = normalizeEmail(email);

  // Search Kajabi contacts using the verified Firebase email.
  const contacts = await fetchAllPages("contacts", {
    "filter[site_id]": KAJABI_SITE_ID,
    "filter[search]": normalizedEmail,
  });

  const matchingContact = contacts.find(
    (contact) =>
      normalizeEmail(contact.attributes?.email) === normalizedEmail
  );

  if (!matchingContact) {
    return null;
  }

  // Retrieve the contact's customer relationship.
  const contactResult = await kajabiGet(
    `contacts/${encodeURIComponent(matchingContact.id)}`
  );

  const contact = contactResult.data;

  const customerId =
    contact?.relationships?.customer?.data?.id;

  if (!customerId) {
    return null;
  }
  const customerResult = await kajabiGet(
    `customers/${encodeURIComponent(customerId)}`
  );

  const kajabiCustomer = customerResult.data;

  if (
    String(kajabiCustomer?.relationships?.site?.data?.id || "") !==
    KAJABI_SITE_ID
  ) {
    return null;
  }

  if (
    normalizeEmail(kajabiCustomer?.attributes?.email) !==
    normalizedEmail
  ) {
    return null;
  }

  return {
    customerId: String(customerId),
    contactId: String(contact.id),
  };
}


async function getKajabiCustomerOffers(customerId) {
  return fetchAllPages(
    `customers/${encodeURIComponent(customerId)}/relationships/offers`
  );
}

async function getKajabiCustomerPurchases(customerId) {
  return fetchAllPages("purchases", {
    "filter[customer_id]": customerId,
  });
}

async function getKajabiCourseOffers(courseId) {
  try {
    const result = await kajabiGet(
      `courses/${encodeURIComponent(courseId)}`,
      { include: "offers" }
    );

    if (!result.data) {
      throw new HttpsError(
        "not-found",
        "The requested Kajabi course could not be found."
      );
    }

    return {
      course: result.data,
      offers: result.data.relationships?.offers?.data || [],
    };
  } catch (error) {
    if (error instanceof HttpsError) {
      throw error;
    }

    if (error.response?.status === 404) {
      throw new HttpsError(
        "not-found",
        "The requested Kajabi course could not be found."
      );
    }

    throw error;
  }
}

async function verifyKajabiCourseAccess(email, courseId) {
  try {
    // 1. Confirm that the requested course exists.
    const courseResult = await getKajabiCourseOffers(courseId);

    const courseOfferIds = new Set(
      courseResult.offers
        .filter((offer) => offer.type === "offers")
        .map((offer) => String(offer.id))
    );

    if (courseOfferIds.size === 0) {
      return {
        success: true,
        status: "denied",
        hasAccess: false,
        reason: "course_has_no_associated_offers",
      };
    }

    // 2. Find the Kajabi customer using the verified Firebase email.
    const customer = await findKajabiCustomerByEmail(email);

    if (!customer) {
      return {
        success: true,
        status: "denied",
        hasAccess: false,
        reason: "kajabi_customer_not_found",
      };
    }

    // 3. Retrieve currently assigned offers and purchases.
    const [customerOffers, purchases] = await Promise.all([
      getKajabiCustomerOffers(customer.customerId),
      getKajabiCustomerPurchases(customer.customerId),
    ]);

    // 4. Check currently assigned offers.
    const assignedOfferIds = new Set(
      customerOffers
        .filter((offer) => offer.type === "offers")
        .map((offer) => String(offer.id))
    );

    const matchingAssignedOfferIds = [...courseOfferIds].filter(
      (id) => assignedOfferIds.has(id)
    );

    if (matchingAssignedOfferIds.length > 0) {
      return {
        success: true,
        status: "allowed",
        hasAccess: true,
        course: {
          id: String(courseResult.course.id),
          title: courseResult.course.attributes?.title || "",
        },
        reason: "matching_assigned_offer",
        matchingOfferIds: matchingAssignedOfferIds,
      };
    }

    // 5. Check purchase records.
    const now = Date.now();

    const matchingPurchases = purchases.filter((purchase) => {
      const attributes = purchase.attributes || {};
      const relationships = purchase.relationships || {};

      const purchaseCustomerId = String(
        relationships.customer?.data?.id || ""
      );

      const purchaseOfferId = String(
        relationships.offer?.data?.id || ""
      );

      const effectiveStart = attributes.effective_start_at
        ? Date.parse(attributes.effective_start_at)
        : NaN;

      const deactivatedAt = attributes.deactivated_at;

      const hasValidStart =
        Number.isFinite(effectiveStart) && effectiveStart <= now;

      const isNotDeactivated =
        deactivatedAt === null ||
        deactivatedAt === undefined ||
        deactivatedAt === "";

      const belongsToCustomer =
        purchaseCustomerId === customer.customerId;

      const belongsToCourseOffer =
        courseOfferIds.has(purchaseOfferId);

      return (
        belongsToCustomer &&
        belongsToCourseOffer &&
        hasValidStart &&
        isNotDeactivated
      );
    });

    const hasAccess = matchingPurchases.length > 0;

    return {
      success: true,
      status: hasAccess ? "allowed" : "denied",
      hasAccess,
      course: {
        id: String(courseResult.course.id),
        title: courseResult.course.attributes?.title || "",
      },
      reason: hasAccess
        ? "matching_active_purchase"
        : "no_valid_course_entitlement",
      matchingPurchaseIds: matchingPurchases.map(
        (purchase) => String(purchase.id)
      ),
    };
  } catch (error) {
    if (error instanceof HttpsError) {
      throw error;
    }

    console.error("KAJABI COURSE ACCESS CHECK ERROR:", {
      status: error.response?.status,
      message: error.response?.data || error.message,
    });

    throw new HttpsError(
      "unavailable",
      "Unable to verify Kajabi course access. Please try again."
    );
  }
}

exports.verifyKajabiCourseAccess = verifyKajabiCourseAccess;
exports.getKajabiSecrets = () => [
  kajabiClientId,
  kajabiClientSecret,
];

exports.checkKajabiCourseAccess = onCall(
  kajabiOptions,
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "Please sign in first."
      );
    }

    const email = normalizeEmail(request.auth.token.email);

    if (!email || request.auth.token.email_verified !== true) {
      throw new HttpsError(
        "failed-precondition",
        "A verified email address is required."
      );
    }

    const courseId = String(request.data?.courseId || "").trim();

    if (!courseId) {
      throw new HttpsError(
        "invalid-argument",
        "Course ID is required."
      );
    }

    return verifyKajabiCourseAccess(email, courseId);
  }
);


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

      // Start with resources returned by the course endpoint.
      const included = Array.isArray(result.included)
        ? [...result.included]
        : [];

      // Create lookup for included resources.
      const resourceMap = new Map();

      const addResource = (item) => {
        if (!item?.id || !item?.type) return;

        const key = `${item.type}:${item.id}`;

        if (!resourceMap.has(key)) {
          resourceMap.set(key, item);
          included.push(item);
        }
      };

      // Build initial resource lookup.
      for (const item of included) {
        if (item?.id && item?.type) {
          resourceMap.set(
            `${item.type}:${item.id}`,
            item
          );
        }
      }

      // Find all lesson resources.
      const lessons = included.filter(
        (item) =>
          item.type === "lessons" ||
          item.type === "lesson"
      );
      // TEMPORARY DIAGNOSTIC:
      // Find one lesson without a media relationship dynamically.
      const lessonWithoutMedia = lessons.find((lesson) => {
        const title = (
          lesson.attributes?.title || ""
        ).toLowerCase();

        const isDocument =
          title.includes("workbook") ||
          title.includes("checklist");

        const hasMedia =
          Boolean(lesson.relationships?.media?.data);

        return !isDocument && !hasMedia;
      });

      if (lessonWithoutMedia) {
        console.log(
          "[KAJABI DIAGNOSTIC] Inspecting lesson:",
          lessonWithoutMedia.attributes?.title
        );

        try {
          const lessonDetail = await fetchSingle(
            "lessons",
            lessonWithoutMedia.id
          );

          console.log(
            "========== INDIVIDUAL LESSON API RESPONSE =========="
          );

          console.log(
            JSON.stringify(lessonDetail, null, 2)
          );

          console.log(
            "========== INDIVIDUAL LESSON API RESPONSE END =========="
          );
        } catch (error) {
          console.error(
            "[KAJABI DIAGNOSTIC] Lesson fetch failed:",
            error.response?.data || error.message
          );
        }
      } else {
        console.log(
          "[KAJABI DIAGNOSTIC] No eligible lesson found."
        );
      }

      console.log(
        "TOTAL LESSONS FOUND:",
        lessons.length
      );

      // Collect media resources separately when Kajabi
      // does not include them in the original response.
      const mediaFetchPromises = [];

      const requestedMediaIds = new Set();

      for (const lesson of lessons) {
        const mediaRelationship =
          lesson.relationships?.media?.data;

        if (!mediaRelationship) continue;

        const relatedMedia = Array.isArray(mediaRelationship)
          ? mediaRelationship
          : [mediaRelationship];

        for (const media of relatedMedia) {
          const mediaId = String(media?.id || "");
          const mediaType = String(
            media?.type || "media"
          );

          if (!mediaId) continue;

          const mediaKey = `${mediaType}:${mediaId}`;

          // Already available in the original response.
          if (resourceMap.has(mediaKey)) continue;

          // Avoid duplicate requests.
          if (requestedMediaIds.has(mediaKey)) continue;

          requestedMediaIds.add(mediaKey);

          mediaFetchPromises.push(
            (async () => {
              try {
                console.log(
                  "[KAJABI MEDIA] Fetching missing media:",
                  mediaId
                );

                const mediaResponse = await fetchSingle(
                  mediaType,
                  mediaId
                );

                // Support both direct resources and
                // JSON:API wrapped responses.
                const payload =
                  mediaResponse?.data ?? mediaResponse;

                const mediaResource =
                  payload?.data ?? payload;

                if (
                  mediaResource &&
                  mediaResource.id &&
                  mediaResource.type
                ) {
                  addResource(mediaResource);

                  console.log(
                    "[KAJABI MEDIA] Successfully resolved:",
                    mediaResource.type,
                    mediaResource.id
                  );
                } else {
                  console.log(
                    "[KAJABI MEDIA] Invalid response:",
                    mediaId,
                    JSON.stringify(mediaResponse)
                  );
                }
              } catch (error) {
                console.error(
                  "[KAJABI MEDIA] Failed to fetch:",
                  mediaId,
                  error.response?.data || error.message
                );
              }
            })()
          );
        }
      }

      // Wait for all individual media requests.
      await Promise.all(mediaFetchPromises);

      console.log(
        "[KAJABI MEDIA] TOTAL INCLUDED RESOURCES:",
        included.length
      );

      // Rebuild lookup after fetching missing media.
      resourceMap.clear();

      for (const item of included) {
        if (item?.id && item?.type) {
          resourceMap.set(
            `${item.type}:${item.id}`,
            item
          );
        }
      }

      // Resolve all lesson relationships.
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
              const relatedType =
                related.type || "media";

              const resource = resourceMap.get(
                `${relatedType}:${related.id}`
              );

              return resource || {
                id: related.id,
                type: relatedType,
                notIncluded: true,
              };
            });
        }

        const mediaResource =
          resolvedRelationships.media?.[0];

        const durationInMinutes =
          mediaResource?.attributes?.duration_in_minutes ??
          lesson.attributes?.duration_in_minutes ??
          null;

        return {
          id: lesson.id,
          type: lesson.type,
          attributes: lesson.attributes || {},
          relationships,
          resolvedRelationships,
          durationInMinutes,
        };
      });

      // Identify all resource types.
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

      // Log lesson-to-media mapping.
      console.log(
        "========== KAJABI LESSON MEDIA MAPPING =========="
      );

      for (const lesson of resolvedLessons) {
        const media = lesson.resolvedRelationships?.media?.[0];

        console.log(
          JSON.stringify({
            lessonId: lesson.id,
            title: lesson.attributes?.title,
            mediaId: media?.id || "NO MEDIA",
            mediaType: media?.type || "UNKNOWN",
            mediaIncluded: media?.notIncluded !== true,
            duration:
              lesson.durationInMinutes ?? "UNKNOWN",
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

