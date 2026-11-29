# ToadGallery ML Model & Asset Manifest

This manifest pins every ML model, vocabulary, OCR dictionary, and document-segmentation asset used by `rust/crates/ml`.

- **Current live origin:** `https://models.ente.com` (via `MODEL_ASSET_BASE_URL` in `rust/crates/ml/src/assets.rs`)
- **Target ToadGallery origin:** `https://github.com/dukeoftoad/toadGALLERY/releases/download/ml-models-v1` (do not switch `MODEL_ASSET_BASE_URL` until all licensed assets below are uploaded to the `ml-models-v1` release)

| Feature | Model / Asset | Filename (`url_path`) | Size (bytes) | SHA-256 | Provenance / License Note |
|---|---|---|---:|---|---|
| Face detection | `Model::FaceDetection` | `yolov5s_face_640_640_static_b1.onnx` | 32,355,091 | `e047647409403d52696035ecd445792173e50d7fbdcccac97b958a585db9aa3d` | Ente-provided ONNX asset (verify YOLOv5 / redistribution terms before mirroring) |
| Face embedding | `Model::FaceEmbedding` | `mobilefacenet_portable_static_b1.onnx` | 5,278,803 | `0763fc33f54e138476194da95987e133b3e976075a6b1d3e1b2caedb251b1a36` | Ente-provided ONNX asset (verify redistribution terms before mirroring) |
| Semantic search (image) | `Model::ClipImage` | `mobileclip_s2_image_gelu_opset20.onnx` | 143,057,352 | `205a430af825e501c5138e5bb9abea942482a7a4fd4a680e98e47cf0830dce7e` | Ente-provided MobileCLIP-S2 ONNX asset (>100 MB; host as Release asset, never Git blob) |
| Semantic search (text) | `Model::ClipText` | `mobileclip_s2_text_opset18_quant.onnx` | 67,144,712 | `d92f33dfcff83077fc2e0d3414250710efbb51795dfd89767bdbefb5fdc47322` | Ente-provided MobileCLIP-S2 quantized text ONNX |
| Semantic search (vocab) | `Model::ClipText` | `bpe_simple_vocab_16e6.txt` | 3,194,984 | `67603cfda2e032ad77b5f8808af37789d590db664b26df8705d2bf8b3c553fc8` | OpenAI CLIP BPE vocabulary |
| Pet face detection | `Model::PetFaceDetection` | `yolov5s_pet_face_fp16_V2.onnx` | 14,758,020 | `7876d97992eeb5f3a9f3b35eff5e0e133012928172a8b005093108d8c3ad2d1c` | Ente-provided ONNX asset |
| Pet face embedding (dog) | `Model::PetFaceEmbeddingDog` | `dog_face_embedding128.onnx` | 4,141,071 | `fb04d781eb1f7adf6ce3432dc0c5873f16cc051b5c98c14c754afb39e2b92462` | Ente-provided ONNX asset |
| Pet face embedding (cat) | `Model::PetFaceEmbeddingCat` | `cat_face_embedding128.onnx` | 4,141,071 | `32b10694a27f6404d2beaddbd64f07ad555f72dccb12ee60a7afe5dcf6aad6cd` | Ente-provided ONNX asset |
| Pet body detection | `Model::PetBodyDetection` | `yolov5s_object_fp16.onnx` | 14,987,107 | `113f0c18632eb2c4f6deebcd40eb01c676492e9b43923c2d336e1b4012fce9ef` | Ente-provided ONNX asset |
| Pet body embedding (dog) | `Model::PetBodyEmbeddingDog` | `dog_body_embedding192.onnx` | 4,569,361 | `1d85aa20358137e30f11c2d0baa9a2248b9997928d501fe15365d1fc57522770` | Ente-provided ONNX asset |
| Pet body embedding (cat) | `Model::PetBodyEmbeddingCat` | `cat_body_embedding192.onnx` | 4,569,361 | `62fb5891e61be69a96510d8ec56e7525a9541b0283e54574d27c86c9b4a26ddf` | Ente-provided ONNX asset |
| OCR text detection | `OcrAssetFile::Det` | `det_fixed_v1.onnx` | 5,548,458 | `f655f119225b579fa8c3cbf64f6bb7cf56a26c9dc211706a25234d70a543ec8c` | PaddleOCR v5 ONNX (Apache-2.0) |
| OCR orientation | `OcrAssetFile::Cls` | `cls_fixed_v1.onnx` | 590,475 | `378d52a73263828d08d4dda37f1d0aac2e36cbd486fdc6351bf309d515610654` | PaddleOCR v5 ONNX (Apache-2.0) |
| OCR recognition | `OcrAssetFile::Rec` | `rec_fixed_v1.onnx` | 17,031,601 | `6dda4c0891af5a70c5b0f618b62588df7f3140616d1c560be5ec6496747b54fd` | PaddleOCR v5 ONNX (Apache-2.0) |
| OCR dictionary | `OcrAssetFile::Dict` | `PP-OCRv5/ppocrv5_dict.txt` | 74,012 | `d1979e9f794c464c0d2e0b70a7fe14dd978e9dc644c0e71f14158cdf8342af1b` | PaddleOCR v5 dictionary (Apache-2.0) |
| Document scanning | `scan::segmentation_model_asset` | `document_segmentation_opt.onnx` | 5,085,426 | `5ddcb87c70cb7674189e6fc148e84a490ca65b282276534210255a777d48a808` | FairScan document segmentation (GPLv3 — see `rust/crates/ml/README.md`) |

## Cutover Checklist

1. Verify redistribution rights for each asset above and upload all files to a dedicated `ml-models-v1` GitHub Release in `dukeoftoad/toadGALLERY`.
2. Update `MODEL_ASSET_BASE_URL` in `rust/crates/ml/src/assets.rs` to `"https://github.com/dukeoftoad/toadGALLERY/releases/download/ml-models-v1"`.
3. Update `mobile/apps/toadgallery/lib/services/remote_assets_service.dart`, `mobile/apps/toadgallery/test/services/remote_assets_service_test.dart`, and `mobile/apps/toadgallery/integration_test/ml_parity_shared.dart` to allow `github.com` / `objects.githubusercontent.com` for the pinned release assets.
4. Run `cargo test -p ente-ml` and `flutter test` to verify checksum & URL resolution.
