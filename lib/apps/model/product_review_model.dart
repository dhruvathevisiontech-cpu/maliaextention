class ProductReviewModel {
  final String reviewerName;
  final String reviewerInitials;
  final String profileImage;
  final double rating;
  final String title;
  final String body;
  final String date;
  final bool verifiedBuyer;
  final List<String> reviewImages;

  ProductReviewModel({
    required this.reviewerName,
    required this.reviewerInitials,
    required this.profileImage,
    required this.rating,
    required this.title,
    required this.body,
    required this.date,
    required this.verifiedBuyer,
    required this.reviewImages,
  });
}
