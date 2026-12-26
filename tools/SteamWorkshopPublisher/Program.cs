using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading;
using Steamworks;

// Official Valve Steamworks.NET ISteamUGC incremental updater for GeminiSilent (AppID 2868840).
// Safe update rules:
//   1. Always updates the existing publishedfileid (3856169758) so every subscriber auto-updates via SteamPipe delta chunks.
//   2. Default mode (--update-content) ONLY updates content/ + changenote (never appends duplicate gallery images,
//      never churns description/links/preview unnecessarily, minimizing Steam automated re-moderation latency).
//   3. Opt-in flags: --update-metadata, --update-preview, --replace-gallery (deletes old previews before adding new ones).
//   4. --update-showcase <absolute path> adds or refreshes 07_update, or 2-4 consecutive GIFs with --showcase-count.
//   5. Optional BaseLib removal requires the matching review receipt and a verified submission.

if (!args.Contains("--confirm-upload")) {
    Console.WriteLine("Usage: SteamWorkshopPublisher --confirm-upload --vdf <path> [--gallery <dir>] [--changenote <text> | --reviewed-text <changelog file>] [--update-metadata] [--update-preview] [--replace-gallery | --update-showcase <absolute path> [--showcase-count 2|3|4] [--fixed-showcase-slots]] [--remove-dependency 3737335127 --review-receipt <path> --review-sha256 <digest>]");
    Console.WriteLine("Default when updating existing item: content/ + changenote ONLY (fast SteamPipe delta, zero duplicate screenshots).");
    return 1;
}

string GetOpt(string name, string fallback) {
    int idx = Array.IndexOf(args, name);
    return (idx >= 0 && idx + 1 < args.Length) ? args[idx + 1] : fallback;
}

string vdfPath = GetOpt("--vdf", "");
if (!File.Exists(vdfPath)) {
    Console.Error.WriteLine("ERROR: Supply the existing Workshop manifest with --vdf.");
    return 2;
}
string wsRoot = Path.GetDirectoryName(Path.GetFullPath(vdfPath))!;
string galleryDir = GetOpt("--gallery", Path.Combine(wsRoot, "gallery"));
string? cliChangeNote = Array.IndexOf(args, "--changenote") >= 0 ? GetOpt("--changenote", "") : null;
bool updateMetadata = args.Contains("--update-metadata");
bool reviewedText = args.Contains("--reviewed-text");
bool updatePreview = args.Contains("--update-preview");
bool replaceGallery = args.Contains("--replace-gallery");

WorkshopVdf manifest;
bool removeDependency;
try {
    var vdfBytes = File.ReadAllBytes(vdfPath);
    manifest = WorkshopVdf.Parse(vdfBytes);
    removeDependency = WorkshopDependency.Requested(args, vdfPath, vdfBytes);
} catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or InvalidDataException
                           or System.Text.Json.JsonException or InvalidOperationException or ArgumentException) {
    Console.Error.WriteLine($"ERROR: {ex.Message}");
    return 2;
}
if (!manifest.IsExpectedTarget) {
    Console.Error.WriteLine("ERROR: Unexpected app, Workshop item, content folder or preview path.");
    return 3;
}
uint appIdNum = uint.Parse(manifest.AppId);
ulong pubIdNum = ulong.Parse(manifest.PublishedFileId);
string contentFolder = Path.Combine(wsRoot, manifest.ContentFolder);
string previewFile = Path.Combine(wsRoot, manifest.PreviewFile);
int visNum = manifest.Visibility;
string title = manifest.Title;
string description = manifest.Description;
string changenote = string.IsNullOrWhiteSpace(cliChangeNote) ? manifest.ChangeNote : cliChangeNote!;
if (reviewedText) {
    try {
        string notes = GetOpt("--reviewed-text", "");
        if (args.Count(a => a == "--reviewed-text") != 1 || !Path.IsPathFullyQualified(notes) ||
            updateMetadata || updatePreview || replaceGallery || cliChangeNote != null)
            throw new InvalidDataException("Reviewed text requires one absolute changelog path without other metadata or note overrides.");
        changenote = manifest.ReviewedNote(File.ReadAllBytes(notes));
    } catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or InvalidDataException) {
        Console.Error.WriteLine($"ERROR: {ex.Message}");
        return 2;
    }
}

if (!Directory.Exists(contentFolder)) {
    Console.Error.WriteLine("ERROR: Workshop content folder missing.");
    return 4;
}
if (!manifest.FitsTextLimits) {
    Console.Error.WriteLine($"ERROR: Title ({Encoding.UTF8.GetByteCount(title)}B/128B) or Description ({Encoding.UTF8.GetByteCount(description)}B/8000B) exceeds Valve UTF-8 limit!");
    return 5;
}

ShowcaseBatch? batch;
try {
    batch = ShowcaseBatch.Open(args);
} catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or InvalidDataException or ArgumentException or PlatformNotSupportedException) {
    Console.Error.WriteLine($"ERROR: {ex.Message}");
    return 2;
}
using var showcase = batch;

if (!SteamAPI.Init()) {
    Console.Error.WriteLine("ERROR: SteamAPI.Init() failed! Ensure Steam desktop client is running and logged into the creator account.");
    return 6;
}

try {
    var appId = new AppId_t(appIdNum);
    var itemId = new PublishedFileId_t(pubIdNum);
    Console.WriteLine($"Updating AppID={appIdNum} Item={pubIdNum}");
    Console.WriteLine($"Mode: Content=True Metadata={updateMetadata} ReviewedText={reviewedText} Preview={updatePreview} ReplaceGallery={replaceGallery} Showcase={showcase != null}");
    Console.WriteLine($"Change note size: {Encoding.UTF8.GetByteCount(changenote)} bytes");

    HashSet<ulong>? children = null;
    if (removeDependency) {
        try {
            children = SteamDependency.Read();
        } catch (Exception ex) {
            Console.Error.WriteLine($"DEPENDENCY_PREFLIGHT_FAILED No update submitted. {ex.Message}");
            return 9;
        }
    }

    // Default content updates do not issue a gallery query. Resolve any target
    // before creating the update handle so failures leave the item untouched.
    uint existingExtraPreviews = 0;
    if (replaceGallery || showcase != null || reviewedText) {
        if ((showcase != null || reviewedText) && SteamUtils.GetAppID() != appId)
            throw new InvalidOperationException("Wrong Steam application for showcase update.");
        var q = SteamUGC.CreateQueryUGCDetailsRequest(new[] { itemId }, 1);
        if (q == UGCQueryHandle_t.Invalid)
            throw new InvalidOperationException("Invalid gallery query.");
        try {
            if (!SteamUGC.SetReturnAdditionalPreviews(q, true))
                throw new Exception("Gallery query unavailable");
            bool qDone = false, queryFailed = false;
            SteamUGCQueryCompleted_t qRes = default;
            using var qCb = CallResult<SteamUGCQueryCompleted_t>.Create((r, io) => { qRes = r; queryFailed = io; qDone = true; });
            var request = SteamUGC.SendQueryUGCRequest(q);
            if (request == SteamAPICall_t.Invalid)
                throw new InvalidOperationException("Gallery query did not start.");
            qCb.Set(request);
            var qDead = DateTime.UtcNow.AddSeconds(30);
            while (!qDone && DateTime.UtcNow < qDead) { SteamAPI.RunCallbacks(); Thread.Sleep(40); }
            if (!qDone || queryFailed || qRes.m_eResult != EResult.k_EResultOK ||
                qRes.m_unNumResultsReturned != 1 || !SteamUGC.GetQueryUGCResult(q, 0, out var entry) ||
                entry.m_eResult != EResult.k_EResultOK || entry.m_nPublishedFileId != itemId)
                throw new Exception("Gallery query failed, update cancelled");
            existingExtraPreviews = SteamUGC.GetQueryUGCNumAdditionalPreviews(q, 0);
            if ((showcase != null || reviewedText) &&
                (qRes.m_handle != q || qRes.m_bCachedData || entry.m_nConsumerAppID != appId ||
                 entry.m_ulSteamIDOwner == 0 || entry.m_ulSteamIDOwner != SteamUser.GetSteamID().m_SteamID))
                throw new InvalidOperationException("Unverified owner or application. Cancelled.");
            if (showcase != null) {
                if (!showcase.CanCover(existingExtraPreviews))
                    throw new InvalidOperationException("Unexpected gallery size. Cancelled.");
                var previews = new List<(string Name, bool IsImage)>();
                for (uint i = 0; i < existingExtraPreviews; i++) {
                    if (!SteamUGC.GetQueryUGCAdditionalPreview(q, 0, i, out var url, 2048, out var name, 512, out var type) ||
                        string.IsNullOrWhiteSpace(url) || string.IsNullOrWhiteSpace(name))
                        throw new InvalidOperationException($"Could not identify gallery preview {i}. Cancelled.");
                    previews.Add((name, type == EItemPreviewType.k_EItemPreviewType_Image));
                }
                showcase.ResolveSlots(previews);
            }
        } finally {
            SteamUGC.ReleaseQueryUGCRequest(q);
        }
        if (replaceGallery)
            Console.WriteLine($"Existing additional gallery previews to replace: {existingExtraPreviews}");
    }

    var handle = SteamUGC.StartItemUpdate(appId, itemId);
    if (handle == UGCUpdateHandle_t.Invalid) {
        Console.Error.WriteLine("ERROR: StartItemUpdate returned Invalid handle!");
        return 7;
    }

    // Always push content/ (SteamPipe automatically diffs 1 MB chunks so unchanged .pck files cost ~0 bytes!)
    if (!SteamUGC.SetItemContent(handle, contentFolder)) throw new Exception("SetItemContent failed");

    // The single bilingual body is already in the reviewed manifest. Leave
    // title, visibility, tags, language selection and cover untouched.
    if (reviewedText && !SteamUGC.SetItemDescription(handle, description))
        throw new Exception("Reviewed description rejected. Update cancelled.");
    if (updateMetadata) {
        var visEnum = visNum switch {
            0 => ERemoteStoragePublishedFileVisibility.k_ERemoteStoragePublishedFileVisibilityPublic,
            1 => ERemoteStoragePublishedFileVisibility.k_ERemoteStoragePublishedFileVisibilityFriendsOnly,
            3 => ERemoteStoragePublishedFileVisibility.k_ERemoteStoragePublishedFileVisibilityUnlisted,
            _ => ERemoteStoragePublishedFileVisibility.k_ERemoteStoragePublishedFileVisibilityPrivate
        };
        if (!SteamUGC.SetItemTitle(handle, title)) throw new Exception("SetItemTitle failed");
        if (!SteamUGC.SetItemDescription(handle, description)) throw new Exception("SetItemDescription failed");
        SteamUGC.SetItemUpdateLanguage(handle, "schinese");
        if (!SteamUGC.SetItemVisibility(handle, visEnum)) throw new Exception("SetItemVisibility failed");
        SteamUGC.SetItemTags(handle, new List<string> { "Cosmetics", "Simplified Chinese", "English" }, false);
    }

    if (updatePreview) {
        if (!File.Exists(previewFile)) throw new Exception("Workshop preview file missing.");
        if (!SteamUGC.SetItemPreview(handle, previewFile)) throw new Exception("SetItemPreview failed");
    }

    if (showcase != null) {
        showcase.Stage((index, path) => {
            Console.WriteLine($"Showcase {Path.GetFileName(path)}: {(index is uint i ? $"update slot {i}" : "append one")}");
            return index is uint slot
                ? SteamUGC.UpdateItemPreviewFile(handle, slot, path)
                : SteamUGC.AddItemPreviewFile(handle, path, EItemPreviewType.k_EItemPreviewType_Image);
        });
    } else if (replaceGallery) {
        // Remove in descending index order so indices don't shift
        for (int idx = (int)existingExtraPreviews - 1; idx >= 0; idx--) {
            bool rem = SteamUGC.RemoveItemPreview(handle, (uint)idx);
            if (!rem) throw new Exception("RemoveItemPreview failed");
        }
        var galleryFiles = Directory.GetFiles(galleryDir, "*.jpg").OrderBy(f => f, StringComparer.OrdinalIgnoreCase).ToList();
        if (galleryFiles.Count == 0) throw new Exception("Refusing to replace with an empty gallery");
        foreach (var g in galleryFiles) {
            bool okG = SteamUGC.AddItemPreviewFile(handle, g, EItemPreviewType.k_EItemPreviewType_Image);
            if (!okG) throw new Exception("AddItemPreviewFile failed");
        }
    }

    Console.WriteLine("Submitting SteamPipe delta update...");
    bool subDone = false, submitIoFailure = false;
    SubmitItemUpdateResult_t subRes = default;
    using var subCb = CallResult<SubmitItemUpdateResult_t>.Create((r, io) => { subRes = r; submitIoFailure = io; subDone = true; });
    var submission = SteamUGC.SubmitItemUpdate(handle, changenote);
    if (submission == SteamAPICall_t.Invalid) {
        Console.Error.WriteLine("ERROR: SubmitItemUpdate did not start. No dependency removal attempted.");
        return 8;
    }
    subCb.Set(submission);

    var deadline = DateTime.UtcNow.AddMinutes(15);
    EItemUpdateStatus lastStatus = EItemUpdateStatus.k_EItemUpdateStatusInvalid;
    int lastPct = -1;
    while (!subDone && DateTime.UtcNow < deadline) {
        SteamAPI.RunCallbacks();
        var st = SteamUGC.GetItemUpdateProgress(handle, out ulong processed, out ulong total);
        int pct = total > 0 ? (int)((processed * 100UL) / total) : 0;
        if (st != lastStatus || pct >= lastPct + 10) {
            Console.WriteLine($"  [PROGRESS] status={st} {processed:N0}/{total:N0} B ({pct}%)");
            lastStatus = st;
            lastPct = pct;
        }
        Thread.Sleep(250);
    }

    if (!subDone || subRes.m_eResult != EResult.k_EResultOK ||
        submitIoFailure || subRes.m_nPublishedFileId != itemId) {
        Console.Error.WriteLine($"ERROR: SubmitItemUpdate unverified. No dependency removal attempted. done={subDone} result={subRes.m_eResult}");
        return 8;
    }

    Console.WriteLine($"UPDATE_SUBMIT_OK! PublishedFileId={subRes.m_nPublishedFileId.m_PublishedFileId} needsLegal={subRes.m_bUserNeedsToAcceptWorkshopLegalAgreement}");
    Console.WriteLine($"URL=https://steamcommunity.com/sharedfiles/filedetails/?id={subRes.m_nPublishedFileId.m_PublishedFileId}");
    if (children != null) {
        try {
            if (subRes.m_bUserNeedsToAcceptWorkshopLegalAgreement)
                throw new InvalidOperationException("Workshop agreement pending. No removal attempted.");
            Console.WriteLine(WorkshopDependency.Finish(children, SteamDependency.Read, SteamDependency.Remove));
        } catch (Exception ex) {
            Console.Error.WriteLine($"PARTIAL_SUCCESS Content submitted, dependency removal NOT verified. Inspect the item before any retry. {ex.Message}");
            return 10;
        }
    }
    return 0;
} finally {
    SteamAPI.Shutdown();
}
