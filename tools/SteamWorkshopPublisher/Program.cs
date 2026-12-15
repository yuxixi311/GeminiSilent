using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using Steamworks;

// Official Valve Steamworks.NET ISteamUGC incremental updater for GeminiSilent (AppID 2868840).
// Safe update rules:
//   1. Always updates the existing publishedfileid (3856169758) so every subscriber auto-updates via SteamPipe delta chunks.
//   2. Default mode (--update-content) ONLY updates content/ + changenote (never appends duplicate gallery images,
//      never churns description/links/preview unnecessarily, minimizing Steam automated re-moderation latency).
//   3. Opt-in flags: --update-metadata, --update-preview, --replace-gallery (deletes old previews before adding new ones).

if (!args.Contains("--confirm-upload")) {
    Console.WriteLine("Usage: SteamWorkshopPublisher --confirm-upload --vdf <path> [--gallery <dir>] [--changenote <text>] [--update-metadata] [--update-preview] [--replace-gallery]");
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
bool updatePreview = args.Contains("--update-preview");
bool replaceGallery = args.Contains("--replace-gallery");

string vdfText = File.ReadAllText(vdfPath, Encoding.UTF8);
var kv = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
var matches = Regex.Matches(vdfText, "\"([^\"]*)\"");
if (matches.Count < 17 || (matches.Count - 1) % 2 != 0) {
    Console.Error.WriteLine($"ERROR: Unexpected VDF token count {matches.Count}");
    return 2;
}
for (int i = 1; i + 1 < matches.Count; i += 2) {
    kv[matches[i].Groups[1].Value] = matches[i + 1].Groups[1].Value;
}

uint appIdNum = uint.Parse(kv["appid"]);
ulong pubIdNum = ulong.Parse(kv["publishedfileid"]);
if (kv["contentfolder"] != "content" || kv["previewfile"] != "preview_cover.jpg") {
    Console.Error.WriteLine("ERROR: Expected content and preview_cover.jpg beside the VDF.");
    return 3;
}
string contentFolder = Path.Combine(wsRoot, kv["contentfolder"]);
string previewFile = Path.Combine(wsRoot, kv["previewfile"]);
int visNum = int.Parse(kv["visibility"]);
string title = kv["title"];
string description = kv["description"];
string changenote = string.IsNullOrWhiteSpace(cliChangeNote) ? kv["changenote"] : cliChangeNote!;

if (appIdNum != 2868840 || pubIdNum != 3856169758UL) {
    Console.Error.WriteLine("ERROR: Refusing to target a different app or Workshop item.");
    return 3;
}
if (!Directory.Exists(contentFolder)) {
    Console.Error.WriteLine("ERROR: Workshop content folder missing.");
    return 4;
}
if (Encoding.UTF8.GetByteCount(title) >= 128 || Encoding.UTF8.GetByteCount(description) >= 8000) {
    Console.Error.WriteLine($"ERROR: Title ({Encoding.UTF8.GetByteCount(title)}B/128B) or Description ({Encoding.UTF8.GetByteCount(description)}B/8000B) exceeds Valve UTF-8 limit!");
    return 5;
}

if (!SteamAPI.Init()) {
    Console.Error.WriteLine("ERROR: SteamAPI.Init() failed! Ensure Steam desktop client is running and logged into the creator account.");
    return 6;
}

try {
    var appId = new AppId_t(appIdNum);
    var itemId = new PublishedFileId_t(pubIdNum);
    Console.WriteLine($"Updating AppID={appIdNum} Item={pubIdNum}");
    Console.WriteLine($"Mode: Content=True Metadata={updateMetadata} Preview={updatePreview} ReplaceGallery={replaceGallery}");
    Console.WriteLine($"Change note size: {Encoding.UTF8.GetByteCount(changenote)} bytes");

    // If replacing gallery, inspect current preview count first so we remove old ones cleanly (zero duplicates!)
    uint existingExtraPreviews = 0;
    if (replaceGallery) {
        var q = SteamUGC.CreateQueryUGCDetailsRequest(new[] { itemId }, 1);
        if (!SteamUGC.SetReturnAdditionalPreviews(q, true)) {
            SteamUGC.ReleaseQueryUGCRequest(q);
            throw new Exception("Gallery query unavailable");
        }
        bool qDone = false, queryFailed = false;
        SteamUGCQueryCompleted_t qRes = default;
        var qCb = CallResult<SteamUGCQueryCompleted_t>.Create((r, io) => { qRes = r; queryFailed = io; qDone = true; });
        qCb.Set(SteamUGC.SendQueryUGCRequest(q));
        var qDead = DateTime.UtcNow.AddSeconds(30);
        while (!qDone && DateTime.UtcNow < qDead) { SteamAPI.RunCallbacks(); Thread.Sleep(40); }
        try {
            if (!qDone || queryFailed || qRes.m_eResult != EResult.k_EResultOK ||
                qRes.m_unNumResultsReturned != 1 || !SteamUGC.GetQueryUGCResult(q, 0, out var entry) ||
                entry.m_eResult != EResult.k_EResultOK || entry.m_nPublishedFileId != itemId)
                throw new Exception("Gallery query failed, update cancelled");
            existingExtraPreviews = SteamUGC.GetQueryUGCNumAdditionalPreviews(q, 0);
        } finally {
            SteamUGC.ReleaseQueryUGCRequest(q);
        }
        Console.WriteLine($"Existing additional gallery previews to replace: {existingExtraPreviews}");
    }

    var handle = SteamUGC.StartItemUpdate(appId, itemId);
    if (handle == UGCUpdateHandle_t.Invalid) {
        Console.Error.WriteLine("ERROR: StartItemUpdate returned Invalid handle!");
        return 7;
    }

    // Always push content/ (SteamPipe automatically diffs 1 MB chunks so unchanged .pck files cost ~0 bytes!)
    if (!SteamUGC.SetItemContent(handle, contentFolder)) throw new Exception("SetItemContent failed");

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

    if (replaceGallery) {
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
    bool subDone = false;
    SubmitItemUpdateResult_t subRes = default;
    var subCb = CallResult<SubmitItemUpdateResult_t>.Create((r, io) => { subRes = r; subDone = true; });
    subCb.Set(SteamUGC.SubmitItemUpdate(handle, changenote));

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

    if (!subDone || subRes.m_eResult != EResult.k_EResultOK) {
        Console.Error.WriteLine($"ERROR: SubmitItemUpdate failed! done={subDone} result={subRes.m_eResult}");
        return 8;
    }

    Console.WriteLine($"UPDATE_SUBMIT_OK! PublishedFileId={subRes.m_nPublishedFileId.m_PublishedFileId} needsLegal={subRes.m_bUserNeedsToAcceptWorkshopLegalAgreement}");
    Console.WriteLine($"URL=https://steamcommunity.com/sharedfiles/filedetails/?id={subRes.m_nPublishedFileId.m_PublishedFileId}");
    return 0;
} finally {
    SteamAPI.Shutdown();
}
