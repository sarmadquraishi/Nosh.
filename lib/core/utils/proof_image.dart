import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

const maxProofBytes = 300 * 1024;
const maxProofEdge = 1280;

bool proofBytesOk(int bytes) => bytes > 0 && bytes <= maxProofBytes;

/// Decodes, scales to [maxProofEdge], and JPEG-compresses under [maxProofBytes].
Uint8List? compressProofImage(Uint8List raw) {
  final decoded = img.decodeImage(raw);
  if (decoded == null) return null;
  var picture = decoded;
  final longest = picture.width > picture.height ? picture.width : picture.height;
  if (longest > maxProofEdge) {
    final scale = maxProofEdge / longest;
    picture = img.copyResize(
      picture,
      width: (picture.width * scale).round(),
      height: (picture.height * scale).round(),
    );
  }
  var quality = 80;
  var encoded = img.encodeJpg(picture, quality: quality);
  while (encoded.length > maxProofBytes && quality > 25) {
    quality -= 10;
    encoded = img.encodeJpg(picture, quality: quality);
  }
  if (!proofBytesOk(encoded.length)) return null;
  return encoded;
}

String encodeProofBase64(Uint8List jpeg) => base64Encode(jpeg);

Uint8List decodeProofBase64(String value) => base64Decode(value);

/// Picks a gallery image. Swap this for a Storage-backed source later.
abstract class ProofImageSource {
  Future<Uint8List?> pickCompressed();
}

class GalleryProofImageSource implements ProofImageSource {
  GalleryProofImageSource({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pickCompressed() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;
    final raw = await picked.readAsBytes();
    return compressProofImage(raw);
  }
}
