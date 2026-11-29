# ToadGallery De-Ente and Offline Audit

**Audit date:** 2026-11-29  
**Checkout reviewed:** `main` at `c51ebed`  
**Scope:** ToadGallery product behavior and the dependencies it uses. This is not a blanket rename of every Ente-derived package or product in the monorepo.

## Executive Summary

ToadGallery has made substantial progress toward a local-first, Ente-independent product. The checked-out app is forced into local gallery mode, its sync service performs device-local synchronization and skips remote sync, and recent commits remove signup walls and stale cloud overlays. The open first-run cleanup PR continues the visible rebrand.

This is not yet a strict offline application. The app constructs network clients during startup, ML assets are downloaded from `models.ente.com` after ML is enabled, and optional features retain remote dependencies for updates, Rewind/music, map tiles, and Ente-derived account or sharing flows. Some of these paths are gated or may be unreachable in the current product mode; the code inventory alone does not prove that they generate requests in normal use.

The current UI describes ML as on-device, but does not identify Ente as the source of the downloaded models. Project READMEs make a blanket Ente-model attribution, while the Rust model catalog records model keys, file sizes, URLs, and checksums rather than per-model provenance and license details. The target should be transparent and narrow: identify Ente-provided models at ML consent/settings or model-status surfaces, retain third-party license notices, and avoid Ente branding across unrelated app surfaces. All model binaries and related ML assets used by ToadGallery should be served from the ToadGallery GitHub repository, not fetched from Ente-hosted model URLs, subject to confirming redistribution rights for each asset. The current repository already versions catalog/checksum metadata separately from downloaded model files; a shared Rust URL-origin helper now makes a later host cutover one-point, but the live origin remains unchanged until replacement assets are published.

## Scope and Definitions

- **Local processing:** photos and derived ML outputs are processed and stored on the device.
- **Permitted network exception:** model downloads are allowed from repository-owned GitHub assets; the user should be told when enabling ML may initiate them. Normal gallery use should not depend on cloud accounts or remote sync.
- **Cloud feature:** account-backed storage, backup, remote sync, sharing, or server-derived data. These are outside the target product unless deliberately retained as an explicit opt-in.
- **De-Ente:** remove user-facing Ente product identity and dependencies from ToadGallery. Keep accurate provenance, license text, protocol/data compatibility, and internal shared-package identifiers where needed; do not rename them mechanically.

This audit distinguishes code presence from runtime reachability. Several services still support account mode, but `LocalSettings.appMode` currently returns `AppMode.localGallery` and `isLocalGalleryMode` derives from it. Existing cloud-oriented classes should be removed or retained only after checking their call paths and migration/compatibility requirements.

## Current Product State

| Area | Observed state | Implication |
|---|---|---|
| Product mode | `LocalSettings.appMode` returns `AppMode.localGallery`; its setter persists that same mode. | Local Gallery is the current product path, not merely an optional mode. |
| Gallery sync | `SyncService._doSync()` runs local sync and Android offline-import metadata processing, then logs that it skips remote sync. | The ordinary sync entry point is local-only in this mode. Keep a regression test for that boundary. |
| ML | Face recognition/clustering, CLIP search, pet recognition, OCR, document scanning, and smart-memory computations are implemented through Flutter/Rust paths. | Local ML is a core differentiator; preserve it while removing cloud coupling. |
| Model provisioning | Enabling ML starts ML and indexing. ML service pre-downloads missing assets after consent; Rust's asset store fetches model files from `models.ente.com`. | Model download is a network exception and should be clearly disclosed, retriable, and separate from any upload claim. |
| Consent copy | The ML consent string says extraction happens on-device and that generated biometric information is end-to-end encrypted. | The local-processing claim is relevant; the E2E-encryption wording appears account-oriented and should be reviewed for a local-only product. |
| Network clients | `main.dart` initializes `NetworkClient`, and `ServiceLocator` exposes Ente, general, and download Dio clients. | Client construction is not itself proof of a request; audit call sites and remove unused cloud clients only after reachability checks. |
| Account/cloud code | Gateways, account screens, uploader, sharing and remote models remain in the app tree. | Local mode does not equal deletion of cloud capability. Classify each path as unreachable, compatibility-only, optional, or product-critical before removal. |
| Attribution | Root/mobile READMEs say the app uses Ente ML models under their respective licenses. The local consent sheet does not name Ente or identify the model download. | Add focused model attribution and a source/license inventory; do not brand the whole app as Ente-derived. |
| Model origin configuration | Rust indexing models, OCR models, and document-scanner model now route through one `model_asset_url` helper; its base is still `https://models.ente.com`. | The origin can be changed consistently after ToadGallery publishes the full asset set; no runtime cutover has happened yet. |

Key implementation references: [local settings](mobile/apps/toadgallery/lib/settings/local_settings.dart), [app mode](mobile/apps/toadgallery/lib/app_mode.dart), [sync service](mobile/apps/toadgallery/lib/services/sync/sync_service.dart), [startup](mobile/apps/toadgallery/lib/main.dart), [network client](mobile/apps/toadgallery/lib/core/network/network.dart), [service locator](mobile/apps/toadgallery/lib/service_locator.dart), [ML consent UI](mobile/apps/toadgallery/lib/ui/settings/ml/ml_consent_sheet.dart), and [English ML consent strings](mobile/packages/strings/lib/l10n/arb/strings_en.arb).

## ML Features and Model Attribution

The model catalog enumerates the following model families. The table describes feature use and current hosting, not independent verification of model ownership or license.

| Feature | Model inventory / implementation | Current source and UI recommendation |
|---|---|---|
| Face recognition and people clustering | Face detection and face embedding models; Flutter ML service, Rust `Model::FaceDetection` / `Model::FaceEmbedding`, local people store. | Currently constructed under `models.ente.com`; migrate the model and metadata to versioned assets attached to the ToadGallery GitHub repository. Disclose source and download behavior in ML consent/settings; keep generated face data local. |
| Semantic image search | CLIP image model and CLIP text model plus vocabulary; semantic search and text embedding paths. | Currently hosted under `models.ente.com`; migrate both model files and vocabulary to repository-owned GitHub assets. Attribute on Magic Search/ML information surfaces, not in general navigation or branding. |
| Pet recognition | Pet face/body detection and dog/cat embeddings; conditional on the pet-recognition setting and feature flag. | Currently hosted from the same model endpoint; migrate all enabled pet model files and metadata to the repository. Show attribution only when this feature is available/enabled, and note the extra model download. |
| OCR text search | Detection, classification, recognition ONNX assets and a vocabulary file; Rust OCR, with a platform-specific Vision backend available on supported platforms. | Four Rust OCR assets currently use `models.ente.com`; migrate the model files and dictionary where used. Identify platform-specific backend behavior before promising identical downloads. |
| Document scanning | Document segmentation model in the Rust scanner. | Currently uses `models.ente.com`; migrate if the scanner is included/reachable in the mobile product. |
| Smart memories / related ML | Uses face and/or CLIP results and local ML databases; feature paths vary by mode and settings. | Explain that results are computed locally; link to the relevant model list rather than repeating generic Ente branding throughout the experience. |

Evidence: [model family enum](rust/crates/ml/src/models.rs), [model asset catalog and checksums](rust/crates/ml/src/assets.rs), [OCR asset catalog](rust/crates/ml/src/ocr/assets.rs), [document scan model](rust/crates/ml/src/scan/mod.rs), [Flutter/Rust ML bridge](rust/bindings/frb/photos/src/api/ml_indexing_api.rs), [ML model download service](mobile/apps/toadgallery/lib/services/machine_learning/ml_model_download_service.dart), [ML service](mobile/apps/toadgallery/lib/services/machine_learning/ml_service.dart), and [semantic search](mobile/apps/toadgallery/lib/services/machine_learning/semantic_search/semantic_search_service.dart).

### Attribution and Licensing Gap

The catalog verifies downloaded files with pinned size and SHA-256 values, but does not encode per-model authors, upstream project, license, or attribution text. The [Rust ML README](rust/crates/ml/README.md) specifically attributes the FairScan document segmentation model and adapted scanner code to GPLv3 sources; it does not establish provenance for the face, CLIP, or pet models. The top-level [README](README.md) makes a broad Ente-model statement, but it is not a per-model license inventory.

Before adding precise UI wording, record provenance and license for each shipped/downloaded model and vocabulary asset. Use language such as “Model files are provided by Ente and downloaded when you enable [feature]” only where that provenance is verified. Keep model attribution separate from the statement that photo inference runs on-device. Preserve required license notices even if visible Ente branding is limited to ML surfaces.

## Binary Maintenance: Ente and ToadGallery

### What Public Ente Source Shows

Ente's public Photos source keeps model catalog metadata in its main source repository, not the model binaries themselves. Its Rust ML catalog records each model's key, filename, byte size, and SHA-256, then builds download URLs under `models.ente.com`; OCR and document-scan catalogs do the same for their assets. Public source does not identify a private model submodule or private Git repo. The public `.gitmodules` file lists a Simple Icons submodule, not model storage, and the public asset catalogs point to the external model host. This establishes the client-side maintenance pattern, but cannot reveal whether Ente uses a private publishing repository or CI pipeline behind that host.

Ente also publishes some non-model runtime binaries in separate **public GitHub packaging repositories**: Android's custom ONNX Runtime AAR is resolved from `ente/ort-packaging` Releases, and the FFmpeg AAR from `ente/ffmpeg-packaging` Releases. The app/build configuration pins integrity metadata for these artifacts. The iOS Rust podspec refers to a CocoaPods pod named `EnteOnnxRuntime`, but this checkout contains no app `Podfile`/lockfile or podspec for that dependency, so its publishing source cannot be determined here. These are native runtime dependencies, not ML model weights, but they should be included if the requirement covers every Ente-maintained binary used by ToadGallery.

The recent [Ente PR #14527](https://github.com/ente/ente/pull/14527) adds SHA-256 checks for cached/migrated desktop models and records verification receipts. It improves local cache integrity; it does not move model binaries into Git or identify a private publishing repo. Therefore the strongest public-source conclusion is: **catalog and hashes are maintained in source; model artifacts are served separately; some native binaries are attached to separate public packaging-repo releases; private publishing internals are unknown.**

### What ToadGallery Already Has and What Changed

ToadGallery inherited the same core pattern: tracked Rust catalogs declare model metadata, and `ente_assets::AssetStore` stages downloads, validates size/checksum, and manages the local cache. No model weight files are tracked in the current Git checkout. The inspected ToadGallery Releases page has app packages/source archives but no model assets, so changing the live URLs now would break first-use ML.

As a safe preparatory application of Ente's pattern, Rust model, OCR, and document-scanner URLs now use one `model_asset_url` helper in [the ML asset catalog](rust/crates/ml/src/assets.rs). This keeps the current host intact while making future migration consistent across those asset families. The required next step is publishing licensed artifacts under a dedicated immutable model-assets tag/release in `dukeoftoad/toadGALLERY`, then switching the shared base URL and verifying every file against the pinned catalog. The cutover must also update the [Dart remote-asset host allowlist](mobile/apps/toadgallery/lib/services/remote_assets_service.dart), [ML parity test URL](mobile/apps/toadgallery/integration_test/ml_parity_shared.dart), and [remote-asset host test](mobile/apps/toadgallery/test/services/remote_assets_service_test.dart). Do not copy model weights into an application branch or source archive.

The remaining Ente build-time binary references are visible in [Android ONNX Runtime configuration](mobile/apps/toadgallery/android/app/build.gradle), [FFmpeg Android configuration](mobile/apps/toadgallery/plugins/ffmpeg/android/build.gradle), and the [iOS Rust podspec](mobile/apps/toadgallery/rust_builder/ios/ente_photos_frb.podspec). If “all Ente binaries” includes these, mirror or rebuild the publicly sourced Android artifacts under ToadGallery-controlled releases only after checking licenses, ABI/platform coverage, checksums, and reproducible-build/source requirements; then update Gradle repositories and verification metadata. The iOS pod's source must first be found from the applicable CocoaPods configuration. Public source shows no private model repo, but cannot rule out private publishing infrastructure that is not referenced publicly.

## GitHub-Hosted Model Requirement

**Requirement:** every model and related ML asset used by the ToadGallery app must be hosted under the `dukeoftoad/toadGALLERY` GitHub repository. This includes ONNX weights, CLIP vocabulary/tokenizer data, OCR dictionaries, model manifests/configuration, and any auxiliary runtime assets. The app should no longer download these artifacts directly from `models.ente.com` or other Ente-controlled asset hosts. Keep model provenance and license information in the repo even when files are mirrored.

Use immutable, versioned GitHub Release assets attached to this repository as the default binary host, with a manifest/catalog committed in the repo that pins each asset's version, filename, byte size, SHA-256 digest, feature, and license/provenance record. The current CLIP image model is about 143 MB, above GitHub's 100 MB limit for a regular Git file; do not add large binaries as ordinary Git blobs. If “in the repository” specifically means versioned in the Git tree, use Git LFS and review its storage and bandwidth costs. Release assets remain hosted by the same GitHub repository without inflating the source history.

Before mirroring any Ente-provided or third-party artifact, verify its license and redistribution terms permit hosting from this repository. A checksum proves integrity, not permission to redistribute. If rights are unclear or disallow mirroring, obtain permission or replace the asset with a model that can legally be hosted; do not silently republish it. After migration, update Rust and Flutter asset catalogs together, retain integrity verification, and test that no feature falls back to an Ente model host.

## Network and Cloud Surface Inventory

| Surface | Evidence / trigger | Classification and recommendation |
|---|---|---|
| Startup/network setup | `main.dart` initializes `NetworkClient`; clients are passed into `ServiceLocator`. | Construction alone does not mean a request. Trace requests before removing the client; local gallery startup should succeed with networking unavailable. |
| Remote sync and backup | `SyncService._doSync()` performs local sync and explicitly skips remote sync in the current local-gallery path; upload and account services remain in the codebase. | Keep remote sync disabled by default and add tests proving no account/network call is made by local sync. Remove unreachable cloud UI/services in separate, scoped changes after data-migration review. |
| ML models | Rust model/OCR/scanner assets currently resolve through the shared helper to `https://models.ente.com/...`; ML service may pre-download after ML consent. | Migrate every used model and related asset to versioned GitHub Release assets under `dukeoftoad/toadGALLERY`; update the shared origin and verify checksums. This is the permitted network exception. Explain download sizes/host, offer retry and cached/offline status, and never describe model download as photo upload. Verify redistribution rights first. |
| Native ML/media runtime binaries | Android Gradle resolves ONNX Runtime and FFmpeg AARs from separate Ente packaging-repository Releases; checksums are pinned in build metadata. | Inventory as build-time dependencies distinct from model weights. If ToadGallery must own all Ente-origin binaries, publish authorized/reproducible replacements under this repo and update Gradle resolution plus verification metadata before removing upstream URLs. |
| App updates | `UpdateService` requests `https://ente.com/release-info/independent.json`, gated by `isIndependent()` and platform/package checks. | Ente-hosted optional update check; replace with a ToadGallery-controlled source or make checking explicitly optional. Confirm release builds' gate before treating it as active. |
| Memory/Rewind music and assets | Memory music manifest uses `music.ente.com`; Rewind references `rewind-assets.ente.com` manifests/assets. | Optional remote media, unrelated to core local gallery. Remove, bundle, or make explicitly opt-in with clear offline fallback. |
| Maps | Map layers request OpenStreetMap/HOT tile servers; a 200 MB client cache is configured. | Third-party network access on map use; cached tiles do not make first use offline. Provide an offline-disabled/empty state or package an offline map source if maps are in the offline feature set. |
| Account, sharing, cast, and file URLs | Ente endpoints/gateways and account/sharing code remain; several surfaces are local-mode-gated. | Treat as dormant until reachability is proven. Remove from local product navigation and test that deep links or legacy account state cannot initiate cloud requests. |
| Telemetry/error reporting | Sentry integration code and initialization configuration remain in Dart; PR #1 removes the Android manifest DSN metadata. | Confirm no DSN or event upload is configured in shipped builds. Keep observability local or opt-in if required. |
| External support/store links | Support now routes to the ToadGallery GitHub repository; review-service references still include Ente app-store URLs. | Clean product-facing stale links, but distinguish ordinary outbound links from background telemetry/data transfer. |

The service-level URL inventory is visible in [update service](mobile/apps/toadgallery/lib/services/update_service.dart), [memory music](mobile/apps/toadgallery/lib/services/memories/memory_music_service.dart), [Rewind service](mobile/apps/toadgallery/lib/services/rewind/rewind_service.dart), [map layers](mobile/apps/toadgallery/lib/ui/map/tile/layers.dart), and the [network client](mobile/apps/toadgallery/lib/core/network/network.dart). This is a targeted audit, not a proof that every transitive package or native SDK is network-silent.

## Branding and Compatibility Boundary

User-facing product identity is already mostly ToadGallery: the root README describes a local-first gallery, current support routes point to the ToadGallery repository, and recent commits rename Android widget classes and remove some Ente/ducky art. Remaining Ente references are not all equivalent:

- **User-visible stale identity:** consent/privacy language, update source, review/store destinations, any remaining Ente copy or assets, and account/share screens that are still reachable.
- **Model provenance:** retain accurate Ente attribution where verified, localized to the ML feature or model information and license notice.
- **Internal/upstream-derived identifiers:** `ente_*` packages, Rust crate names, generated protobuf namespaces, API data models, or widget/app-group identifiers may be functional or compatibility-sensitive. Rename only when required for the product and after migration/build impact is understood.
- **Residual cloud behavior:** gateways, endpoint constants, account state, uploads and sharing need path-based reachability review; a textual search alone cannot identify dead code or safely remove schemas.

The current consent disclosure should be aligned with the product promise. In particular, review the E2E-encryption sentence and privacy-policy destination, and state that model files can be downloaded from the model host while photos and inference remain local. Avoid absolute “nothing leaves the device” copy unless outbound model, update, map, music, and support behaviors are clearly excluded or explicitly explained.

## Recent Direction and Open PR

Local history on the reviewed checkout is clean on `main` at `c51ebed` (2026-11-29), parent `49a7ece`. Recent commits indicate a steady transition toward standalone local use:

| Commit | Direction |
|---|---|
| `c51ebed` | Test that the download-decryption support action opens ToadGallery GitHub issues. |
| `49a7ece` | v1.2.1: local face naming, signup-wall removal, ducky cleanup, widget fix, support routing, and removal of several stale cloud-oriented UI surfaces. |
| `a46194b` | Restore tests and new-install local gallery grid defaults. |
| `4e5bad9` | Remove dead sync/app-mode state and unused search locals identified by analysis. |
| `3a2e972` | v1.2.0 cleanup including stale cloud overlays. |
| `14de03c` | v1.2.0 local-only gallery, ToadGallery UI/icons, de-branding, and Android CI work. |

Open [PR #1](https://github.com/dukeoftoad/toadGALLERY/pull/1), “De-ente first run: toad boot splash, onboarding art, providers, telemetry cleanup,” is based on `c51ebed` and has one commit, `ef37d20` (69 files changed; GitHub reported 2/2 checks). It focuses on Android splash/onboarding art, copy, widget provider names, Sentry manifest metadata, and unused assets. It explicitly defers Ente API endpoints and iOS widget/app-group identifiers. Treat this PR as first-run branding progress, not the end of cloud removal. PR metadata is from the public PR page reviewed on the audit date; check current status before acting on it.

## Prioritized Follow-Up Plan

### P0: Make the product promise precise

1. Define a network policy for local-gallery mode: core gallery, search, face recognition, and local memories must not require network; model downloads from this GitHub repository are the only currently agreed runtime exception. Decide whether update checks, maps, music, and outbound account/share flows are removed or explicitly opt-in.
2. Verify redistribution rights for every model and related asset before mirroring. Record source, author, license, attribution, model version, size, and checksum; seek permission or replace any asset whose terms do not allow repository hosting.
3. Migrate all used model binaries and related assets to versioned Release assets attached to `dukeoftoad/toadGALLERY`; commit the pinned asset manifest/catalog and change the shared Rust origin only after the release is complete. Use Git LFS only if the product requirement is to store binaries in the Git tree, after reviewing its quotas and costs.
4. Update the ML consent copy and model status UI to disclose repository host, relevant feature/model families, download behavior, and local processing. Preserve user choice and explain behavior when models are unavailable.
5. Reconcile absolute privacy statements with optional network features and the current product mode.

### P1: Remove or isolate non-model remote features

1. Replace Ente-hosted update checks and Rewind/music feeds for ToadGallery builds.
2. Choose an offline map policy: no tiles in offline mode, explicit online map use, or a separately provisioned offline tile source.
3. Trace account, upload, sharing, cast, billing, push, and remote file paths from navigation/startup. Remove unreachable local-product UI and prevent stale account state from activating cloud sync.
4. Verify telemetry/error reporting configuration across Android manifests, Dart initialization, build flavors, and any native SDK configuration.
5. After license/reproducibility review, replace Ente-hosted ONNX Runtime and FFmpeg build artifacts with ToadGallery-controlled artifacts if the ownership requirement includes native runtime binaries; update Gradle checksums and test all supported ABIs.

### P2: Reduce inherited identity carefully

1. Sweep user-visible strings, assets, release metadata, store links, native labels, and app permissions for stale Ente references.
2. Preserve package/API/storage identifiers unless a product-level rename is necessary; document compatibility and migration impact before changing them.
3. Keep source attribution and licenses for Ente-provided and third-party models even when the general app experience is fully ToadGallery-branded.

## Acceptance and Verification Criteria

- Fresh install and normal gallery browsing work in airplane mode without account setup, sync, update checks, map requests, or media-manifest requests.
- Every ML model and related asset used by the app is fetched from versioned assets under the ToadGallery GitHub repository; no runtime model path contacts `models.ente.com` or another Ente-controlled model host.
- If “all Ente binaries” includes native runtime dependencies, Android builds resolve ONNX Runtime and FFmpeg from ToadGallery-controlled artifacts and verify their pinned digests; no Ente packaging-repo URL remains in the build path.
- The committed asset manifest pins model version, filename, size, SHA-256, feature association, provenance, and license. Repository-hosted artifacts have been checked for redistribution rights; large files are not stored as ordinary Git blobs.
- Granting ML consent clearly indicates any model download. With connectivity, model downloads are integrity-checked and report progress; without connectivity, local gallery remains usable and ML failure is understandable/retriable.
- After models are cached, face recognition, clustering, semantic search, OCR where supported, and local-memory computations run with networking disabled.
- Instrumented tests or a controlled network proxy show no photo, face embedding, search query, or local ML database upload from local-gallery flows.
- Map, Rewind/music, support, and update experiences have explicit offline behavior and do not silently make network requests in the background.
- A source search plus runtime tests show no active Ente cloud endpoint calls in the local product; remaining strings/constants are documented as license/provenance, compatibility, dead code, or explicit user-triggered behavior.
- Flutter analyze/tests and relevant Rust tests pass after implementation changes. This report itself does not change application code.

## Audit Limits

This report is based on the checked-out source and Git history plus public GitHub source/release pages. It does not include packet capture, full call-graph/reachability analysis of every gateway, transitive dependency/native SDK review, inspection of Ente's private publishing infrastructure, or legal verification of each model/runtime license. ToadGallery's currently inspected releases do not contain model weights, and model download URLs have intentionally not been switched. Cargo is unavailable in the current environment, so the shared URL helper's Rust test could not be run; editor diagnostics report no errors. These checks are required before claiming that all app traffic is offline-safe or every binary can legally and reliably be redistributed.