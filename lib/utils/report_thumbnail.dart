/// Requests smaller images for public Cloudinary uploads used in report cards.
String? reportThumbnailUrl(String? url, {required int size}) {
  if (url == null) return null;
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host != 'res.cloudinary.com' ||
      uri.hasQuery) {
    return url;
  }

  final parts = uri.pathSegments;
  if (parts.length < 5 ||
      parts[1] != 'image' ||
      parts[2] != 'upload' ||
      !RegExp(r'^v\d+$').hasMatch(parts[3])) {
    return url;
  }

  return uri
      .replace(
        pathSegments: [
          ...parts.take(3),
          'c_limit,w_$size,h_$size',
          'q_auto,f_auto',
          ...parts.skip(3),
        ],
      )
      .toString();
}
