using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Threading;
using Steamworks;

internal static class SteamDependency
{
    static readonly PublishedFileId_t Item = new(WorkshopDependency.Parent);
    static readonly PublishedFileId_t Child = new(WorkshopDependency.Child);

    static T Wait<T>(SteamAPICall_t request, string operation) where T : struct
    {
        if (request == SteamAPICall_t.Invalid)
            throw new InvalidOperationException($"{operation} did not start.");
        bool done = false, failed = false;
        T result = default;
        using var callback = CallResult<T>.Create((r, io) => { result = r; failed = io; done = true; });
        callback.Set(request);
        var timer = Stopwatch.StartNew();
        while (!done && timer.Elapsed < TimeSpan.FromSeconds(30)) {
            SteamAPI.RunCallbacks();
            if (!done) Thread.Sleep(40);
        }
        if (!done || failed)
            throw new InvalidOperationException($"{operation} timed out or returned an I/O failure.");
        return result;
    }

    internal static HashSet<ulong> Read()
    {
        var app = new AppId_t(WorkshopDependency.App);
        if (SteamUtils.GetAppID() != app) throw new InvalidOperationException("Wrong Steam app.");
        var query = SteamUGC.CreateQueryUGCDetailsRequest([Item], 1);
        if (query == UGCQueryHandle_t.Invalid) throw new InvalidOperationException("Invalid child query.");
        try {
            if (!SteamUGC.SetReturnChildren(query, true) || !SteamUGC.SetAllowCachedResponse(query, 0))
                throw new InvalidOperationException("Cannot request uncached Workshop children.");
            var result = Wait<SteamUGCQueryCompleted_t>(SteamUGC.SendQueryUGCRequest(query), "Child query");
            if (result.m_handle != query || result.m_eResult != EResult.k_EResultOK ||
                result.m_unNumResultsReturned != 1 || !SteamUGC.GetQueryUGCResult(query, 0, out var entry))
                throw new InvalidOperationException("Workshop child query failed.");
            WorkshopDependency.CheckQuery(entry.m_eResult == EResult.k_EResultOK, result.m_bCachedData,
                result.m_unNumResultsReturned, entry.m_nConsumerAppID.m_AppId, entry.m_nPublishedFileId.m_PublishedFileId,
                entry.m_ulSteamIDOwner, SteamUser.GetSteamID().m_SteamID, entry.m_unNumChildren);
            var ids = new PublishedFileId_t[entry.m_unNumChildren];
            if (ids.Length > 0 && !SteamUGC.GetQueryUGCChildren(query, 0, ids, entry.m_unNumChildren))
                throw new InvalidOperationException("Workshop child list unavailable.");
            var children = WorkshopDependency.CheckedChildren(entry.m_unNumChildren,
                ids.Select(id => id.m_PublishedFileId).ToArray());
            Console.WriteLine($"DEPENDENCY_READ item={WorkshopDependency.Parent} child={WorkshopDependency.Child} present={children.Contains(WorkshopDependency.Child)} count={children.Count}");
            return children;
        } finally {
            SteamUGC.ReleaseQueryUGCRequest(query);
        }
    }

    internal static void Remove()
    {
        Console.WriteLine($"DEPENDENCY_REMOVAL_ATTEMPT item={Item} child={Child}");
        var result = Wait<RemoveUGCDependencyResult_t>(SteamUGC.RemoveDependency(Item, Child), "RemoveDependency");
        WorkshopDependency.CheckRemoval(result.m_eResult == EResult.k_EResultOK,
            result.m_nPublishedFileId.m_PublishedFileId, result.m_nChildPublishedFileId.m_PublishedFileId);
    }
}
