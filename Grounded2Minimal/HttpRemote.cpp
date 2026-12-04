// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2025 x0reaxeax

// Prevent Windows.h from pulling in winsock.h so Winsock2 can be included cleanly.
#ifndef _WINSOCKAPI_
#define _WINSOCKAPI_
#endif

#include "HttpRemote.hpp"
#include "RemoteUiHtml.hpp"
#include "RemoteCatalogData.hpp"

#include "Grounded2Minimal.hpp"
#include "CheatManager.hpp"
#include "Command.hpp"
#include "CoreUtils.hpp"
#include "ItemSpawner.hpp"
#include "Logging.hpp"
#include "UnrealUtils.hpp"

#include <WinSock2.h>
#include <WS2tcpip.h>
#include <iphlpapi.h>

#include <algorithm>
#include <atomic>
#include <cctype>
#include <chrono>
#include <climits>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <mutex>
#include <random>
#include <sstream>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>
#include <wincrypt.h>
#include <wininet.h>

#pragma comment(lib, "ws2_32.lib")
#pragma comment(lib, "iphlpapi.lib")
#pragma comment(lib, "advapi32.lib")
#pragma comment(lib, "wininet.lib")

namespace HttpRemote {
    namespace {
        constexpr uint16_t kDefaultPort = 8765;
        constexpr const char* kConfigFile = "G2MinimalConfig.ini";

        std::atomic<bool> g_bRunning{ false };
        std::atomic<bool> g_bStopRequested{ false };
        std::thread g_ServerThread;
        SOCKET g_ListenSocket = INVALID_SOCKET;
        uint16_t g_uPort = kDefaultPort;
        std::string g_szAccessToken;
        // Absolute path to tools/remote-web (editable UI served live from disk).
        std::string g_szUiRoot;

        std::mutex g_CacheMutex;
        std::vector<UnrealUtils::DataTableInfo> g_vDataTables;
        std::vector<std::string> g_vClassNames;
        bool g_bCacheReady = false;

        struct WikiIconCacheEntry {
            bool bMissing = false;
            std::string szContentType;
            std::string szBody;
        };
        std::mutex g_WikiIconMutex;
        std::unordered_map<std::string, WikiIconCacheEntry> g_WikiIconCache;

        struct CheatInfo {
            const char* Id;
            const char* Label;
            CheatManager::CheatManagerFunctionId FunctionId;
            uint64_t DefaultParam1;
        };

        constexpr CheatInfo g_CheatCatalog[] = {
            { "AddWhiteMolars", "Add 1 White Molar", CheatManager::CheatManagerFunctionId::AddWhiteMolars, 1 },
            { "AddGoldMolars", "Add 1 Gold Molar", CheatManager::CheatManagerFunctionId::AddGoldMolars, 1 },
            { "AddRawScience", "Add 1000 Raw Science", CheatManager::CheatManagerFunctionId::AddRawScience, 1000 },
            { "ToggleHud", "Toggle HUD", CheatManager::CheatManagerFunctionId::ToggleHud, 0 },
            { "UnlockAllRecipes", "Unlock All Recipes", CheatManager::CheatManagerFunctionId::UnlockAllRecipes, 0 },
            { "UnlockAllLandmarks", "Unlock All Landmarks", CheatManager::CheatManagerFunctionId::UnlockAllLandmarks, 0 },
            { "UnlockMutations", "Unlock All Mutations", CheatManager::CheatManagerFunctionId::UnlockMutations, 0 },
            { "UnlockScabs", "Unlock All SCA.Bs", CheatManager::CheatManagerFunctionId::UnlockScabs, 0 },
            { "ToggleAnalyzer", "Toggle Analyzer", CheatManager::CheatManagerFunctionId::ToggleAnalyzer, 0 },
            { "ToggleGod", "Toggle God Mode", CheatManager::CheatManagerFunctionId::ToggleGod, 0 },
            { "ToggleStamina", "Toggle Inf Stamina", CheatManager::CheatManagerFunctionId::ToggleStamina, 0 },
            { "UnlockOmniTool", "Unlock OT Upgrades", CheatManager::CheatManagerFunctionId::UnlockOmniTool, 6 },
            { "BuildAllBuildings", "Build All Structures", CheatManager::CheatManagerFunctionId::BuildAllBuildings, 0 },
        };

        std::string JsonEscape(const std::string& szInput) {
            std::string szOut;
            szOut.reserve(szInput.size() + 8);
            for (char c : szInput) {
                switch (c) {
                case '\\': szOut += "\\\\"; break;
                case '"': szOut += "\\\""; break;
                case '\n': szOut += "\\n"; break;
                case '\r': szOut += "\\r"; break;
                case '\t': szOut += "\\t"; break;
                default:
                    if (static_cast<unsigned char>(c) < 0x20) {
                        char buf[8];
                        sprintf_s(buf, "\\u%04x", static_cast<unsigned char>(c));
                        szOut += buf;
                    } else {
                        szOut += c;
                    }
                    break;
                }
            }
            return szOut;
        }

        std::string ToLower(std::string sz) {
            std::transform(sz.begin(), sz.end(), sz.begin(), [](unsigned char c) {
                return static_cast<char>(std::tolower(c));
            });
            return sz;
        }

        bool IEquals(const std::string& a, const std::string& b) {
            return ToLower(a) == ToLower(b);
        }

        std::string UrlDecode(const std::string& szIn) {
            std::string szOut;
            szOut.reserve(szIn.size());
            for (size_t i = 0; i < szIn.size(); ++i) {
                if (szIn[i] == '+' ) {
                    szOut += ' ';
                } else if (szIn[i] == '%' && i + 2 < szIn.size()) {
                    auto Hex = [](char c) -> int {
                        if (c >= '0' && c <= '9') return c - '0';
                        if (c >= 'a' && c <= 'f') return c - 'a' + 10;
                        if (c >= 'A' && c <= 'F') return c - 'A' + 10;
                        return -1;
                    };
                    int hi = Hex(szIn[i + 1]);
                    int lo = Hex(szIn[i + 2]);
                    if (hi >= 0 && lo >= 0) {
                        szOut += static_cast<char>((hi << 4) | lo);
                        i += 2;
                    } else {
                        szOut += szIn[i];
                    }
                } else {
                    szOut += szIn[i];
                }
            }
            return szOut;
        }

        std::string ExtractJsonString(const std::string& szBody, const std::string& szKey) {
            const std::string szNeedle = "\"" + szKey + "\"";
            size_t pos = szBody.find(szNeedle);
            if (pos == std::string::npos) {
                return {};
            }
            pos = szBody.find(':', pos + szNeedle.size());
            if (pos == std::string::npos) {
                return {};
            }
            ++pos;
            while (pos < szBody.size() && (szBody[pos] == ' ' || szBody[pos] == '\t')) {
                ++pos;
            }
            if (pos >= szBody.size()) {
                return {};
            }
            if (szBody[pos] == '"') {
                ++pos;
                std::string szValue;
                while (pos < szBody.size() && szBody[pos] != '"') {
                    if (szBody[pos] == '\\' && pos + 1 < szBody.size()) {
                        szValue += szBody[pos + 1];
                        pos += 2;
                        continue;
                    }
                    szValue += szBody[pos++];
                }
                return szValue;
            }
            size_t end = pos;
            while (end < szBody.size() &&
                szBody[end] != ',' &&
                szBody[end] != '}' &&
                szBody[end] != ' ' &&
                szBody[end] != '\n' &&
                szBody[end] != '\r') {
                ++end;
            }
            return szBody.substr(pos, end - pos);
        }

        int32_t ExtractJsonInt(const std::string& szBody, const std::string& szKey, int32_t iDefault) {
            std::string sz = ExtractJsonString(szBody, szKey);
            if (sz.empty()) {
                return iDefault;
            }
            try {
                return static_cast<int32_t>(std::stol(sz));
            } catch (...) {
                return iDefault;
            }
        }

        bool ExtractJsonBool(const std::string& szBody, const std::string& szKey, bool bDefault) {
            std::string sz = ToLower(ExtractJsonString(szBody, szKey));
            if (sz.empty()) {
                return bDefault;
            }
            if (sz == "true" || sz == "1") {
                return true;
            }
            if (sz == "false" || sz == "0") {
                return false;
            }
            return bDefault;
        }

        std::string GetQueryParam(const std::string& szPath, const std::string& szKey) {
            size_t q = szPath.find('?');
            if (q == std::string::npos) {
                return {};
            }
            std::string szQuery = szPath.substr(q + 1);
            std::stringstream ss(szQuery);
            std::string szPart;
            while (std::getline(ss, szPart, '&')) {
                size_t eq = szPart.find('=');
                std::string k = eq == std::string::npos ? szPart : szPart.substr(0, eq);
                std::string v = eq == std::string::npos ? "" : szPart.substr(eq + 1);
                if (UrlDecode(k) == szKey) {
                    return UrlDecode(v);
                }
            }
            return {};
        }

        std::string StripQuery(const std::string& szPath) {
            size_t q = szPath.find('?');
            return q == std::string::npos ? szPath : szPath.substr(0, q);
        }

        std::string GenerateToken(void) {
            static constexpr char kAlphabet[] = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
            std::random_device rd;
            std::mt19937 gen(rd());
            std::uniform_int_distribution<size_t> dist(0, sizeof(kAlphabet) - 2);
            std::string szToken;
            szToken.reserve(6);
            for (int i = 0; i < 6; ++i) {
                szToken += kAlphabet[dist(gen)];
            }
            return szToken;
        }

        std::vector<std::string> GetLanIpv4Addresses(void) {
            std::vector<std::string> vAddresses;
            ULONG ulSize = 0;
            GetAdaptersAddresses(AF_INET, GAA_FLAG_SKIP_ANYCAST | GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER, nullptr, nullptr, &ulSize);
            if (ulSize == 0) {
                return vAddresses;
            }
            std::vector<uint8_t> buffer(ulSize);
            auto* pAddresses = reinterpret_cast<IP_ADAPTER_ADDRESSES*>(buffer.data());
            if (GetAdaptersAddresses(AF_INET, GAA_FLAG_SKIP_ANYCAST | GAA_FLAG_SKIP_MULTICAST | GAA_FLAG_SKIP_DNS_SERVER, nullptr, pAddresses, &ulSize) != NO_ERROR) {
                return vAddresses;
            }

            for (auto* pAdapter = pAddresses; pAdapter != nullptr; pAdapter = pAdapter->Next) {
                if (pAdapter->OperStatus != IfOperStatusUp) {
                    continue;
                }
                if (pAdapter->IfType == IF_TYPE_SOFTWARE_LOOPBACK) {
                    continue;
                }
                for (auto* pUnicast = pAdapter->FirstUnicastAddress; pUnicast != nullptr; pUnicast = pUnicast->Next) {
                    if (pUnicast->Address.lpSockaddr == nullptr ||
                        pUnicast->Address.lpSockaddr->sa_family != AF_INET) {
                        continue;
                    }
                    char szIp[INET_ADDRSTRLEN] = {};
                    auto* pSin = reinterpret_cast<sockaddr_in*>(pUnicast->Address.lpSockaddr);
                    if (inet_ntop(AF_INET, &pSin->sin_addr, szIp, sizeof(szIp)) != nullptr) {
                        std::string sz = szIp;
                        if (sz != "127.0.0.1") {
                            vAddresses.push_back(sz);
                        }
                    }
                }
            }
            return vAddresses;
        }

        std::string PickPreferredLanIp(const std::vector<std::string>& vAddresses) {
            auto score = [](const std::string& sz) -> int {
                if (sz.rfind("192.168.", 0) == 0) {
                    return 300;
                }
                if (sz.rfind("10.", 0) == 0) {
                    return 200;
                }
                if (sz.rfind("172.", 0) == 0) {
                    // 172.16.0.0 – 172.31.255.255
                    const auto iDot = sz.find('.', 4);
                    if (iDot != std::string::npos) {
                        try {
                            const int iSecond = std::stoi(sz.substr(4, iDot - 4));
                            if (iSecond >= 16 && iSecond <= 31) {
                                return 150;
                            }
                        } catch (...) {
                        }
                    }
                }
                if (sz.rfind("169.254.", 0) == 0) {
                    return 10; // link-local — last resort
                }
                return 50;
            };

            std::string szBest;
            int iBest = -1;
            for (const auto& sz : vAddresses) {
                const int iScore = score(sz);
                if (iScore > iBest) {
                    iBest = iScore;
                    szBest = sz;
                }
            }
            return szBest;
        }

        void EnsureCacheLoaded(void) {
            std::lock_guard<std::mutex> lock(g_CacheMutex);
            if (g_bCacheReady) {
                return;
            }
            LogMessage("HttpRemote", "Loading item/class cache for remote UI...");
            DisableGlobalOutput();
            DisableFileLogging();
            UnrealUtils::DumpAllDataTablesAndItems(&g_vDataTables, "Item");
            UnrealUtils::DumpClasses(&g_vClassNames, "BP_");
            EnableFileLogging();
            EnableGlobalOutput();
            g_bCacheReady = true;
            LogMessage(
                "HttpRemote",
                "Remote cache ready: " + std::to_string(g_vDataTables.size()) +
                " tables, " + std::to_string(g_vClassNames.size()) + " classes"
            );
        }

        size_t FindHeaderLine(const std::string& szHeaders, const std::string& szName) {
            const std::string szLowerHeaders = ToLower(szHeaders);
            const std::string szNeedle = ToLower(szName) + ":";
            return szLowerHeaders.find(szNeedle);
        }

        std::string GetHeaderValue(const std::string& szHeaders, const std::string& szName) {
            size_t pos = FindHeaderLine(szHeaders, szName);
            if (pos == std::string::npos) {
                return {};
            }
            size_t valueStart = szHeaders.find(':', pos);
            if (valueStart == std::string::npos) {
                return {};
            }
            ++valueStart;
            size_t lineEnd = szHeaders.find("\r\n", valueStart);
            std::string szLine = szHeaders.substr(
                valueStart,
                lineEnd == std::string::npos ? std::string::npos : lineEnd - valueStart
            );
            size_t start = szLine.find_first_not_of(" \t");
            if (start == std::string::npos) {
                return {};
            }
            return szLine.substr(start);
        }

        bool IsAuthorized(const std::string& szPath, const std::string& szHeaders) {
            if (g_szAccessToken.empty()) {
                return true;
            }
            std::string szToken = GetQueryParam(szPath, "t");
            if (szToken.empty()) {
                szToken = GetQueryParam(szPath, "token");
            }
            if (szToken.empty()) {
                std::string szLine = GetHeaderValue(szHeaders, "Authorization");
                const std::string szBearer = "Bearer ";
                if (szLine.size() >= szBearer.size() &&
                    IEquals(szLine.substr(0, szBearer.size()), szBearer)) {
                    szToken = szLine.substr(szBearer.size());
                } else if (!szLine.empty()) {
                    szToken = szLine;
                }
            }
            if (szToken.empty()) {
                szToken = GetHeaderValue(szHeaders, "X-G2M-Token");
            }
            return IEquals(szToken, g_szAccessToken);
        }

        std::string MakeHttpResponse(
            int iStatus,
            const char* szStatusText,
            const std::string& szContentType,
            const std::string& szBody
        ) {
            std::ostringstream oss;
            oss << "HTTP/1.1 " << iStatus << " " << szStatusText << "\r\n"
                << "Content-Type: " << szContentType << "\r\n"
                << "Content-Length: " << szBody.size() << "\r\n"
                << "Connection: close\r\n"
                << "Access-Control-Allow-Origin: *\r\n"
                << "Access-Control-Allow-Headers: Content-Type, Authorization, X-G2M-Token\r\n"
                << "Access-Control-Allow-Methods: GET, POST, OPTIONS\r\n"
                << "Cache-Control: no-store\r\n"
                << "\r\n"
                << szBody;
            return oss.str();
        }

        std::string JsonOk(const std::string& szPayload = "{}") {
            return MakeHttpResponse(200, "OK", "application/json; charset=utf-8", szPayload);
        }

        std::string JsonError(int iStatus, const std::string& szMessage) {
            return MakeHttpResponse(
                iStatus,
                "Error",
                "application/json; charset=utf-8",
                std::string("{\"ok\":false,\"error\":\"") + JsonEscape(szMessage) + "\"}"
            );
        }

        std::string BuildStatusJson(void) {
            std::ostringstream oss;
            oss << "{"
                << "\"ok\":true,"
                << "\"running\":" << (g_G2MOptions.bRunning.load() ? "true" : "false") << ","
                << "\"host\":" << (g_G2MOptions.bIsClientHost ? "true" : "false") << ","
                << "\"port\":" << g_uPort << ","
                << "\"settings\":{"
                << "\"globalCheatMode\":" << (ItemSpawner::GlobalCheatMode.load() ? "true" : "false") << ","
                << "\"buildAnywhere\":" << (g_GameOptions.BuildAnywhere.load() ? "true" : "false") << ","
                << "\"handyGnat\":" << (g_GameOptions.GameStatics.HandyGnatForceEnable.load() ? "true" : "false") << ","
                << "\"autoCompleteBuildings\":" << (g_GameOptions.GameStatics.AutoCompleteBuildings.load() ? "true" : "false") << ","
                << "\"buildingIntegrity\":" << (g_GameOptions.GameStatics.BuildingIntegrity.load() ? "true" : "false") << ","
                << "\"godMode\":" << (g_GameOptions.GodMode.load() ? "true" : "false") << ","
                << "\"infiniteStamina\":" << (g_GameOptions.InfiniteStamina.load() ? "true" : "false")
                << "}"
                << "}";
            return oss.str();
        }

        std::string BuildPlayersJson(void) {
            std::vector<SDK::APlayerState*> vPlayers;
            DisableGlobalOutput();
            UnrealUtils::DumpConnectedPlayers(&vPlayers, true);
            EnableGlobalOutput();

            std::ostringstream oss;
            oss << "{\"ok\":true,\"players\":[";
            bool bFirst = true;
            for (SDK::APlayerState* lpPlayer : vPlayers) {
                if (nullptr == lpPlayer) {
                    continue;
                }
                int32_t iPlayerId = lpPlayer->PlayerId;
                if (iPlayerId < 0) {
                    continue;
                }
                std::string szName = lpPlayer->GetPlayerName().ToString();
                bool bHost = UnrealUtils::IsPlayerHostAuthority(iPlayerId);
                if (!bFirst) {
                    oss << ",";
                }
                bFirst = false;
                oss << "{\"id\":" << iPlayerId
                    << ",\"name\":\"" << JsonEscape(szName) << "\""
                    << ",\"host\":" << (bHost ? "true" : "false")
                    << "}";
            }
            oss << "]}";
            return oss.str();
        }

        std::string BuildTablesJson(void) {
            EnsureCacheLoaded();
            std::lock_guard<std::mutex> lock(g_CacheMutex);
            std::ostringstream oss;
            oss << "{\"ok\":true,\"tables\":[";
            bool bFirst = true;
            for (const auto& table : g_vDataTables) {
                if (!bFirst) {
                    oss << ",";
                }
                bFirst = false;
                oss << "{\"name\":\"" << JsonEscape(table.szTableName) << "\","
                    << "\"count\":" << table.vszItemNames.size() << "}";
            }
            oss << "]}";
            return oss.str();
        }

        std::string BuildItemsJson(const std::string& szTable, const std::string& szFilter) {
            EnsureCacheLoaded();
            std::lock_guard<std::mutex> lock(g_CacheMutex);
            const UnrealUtils::DataTableInfo* lpTable = nullptr;
            for (const auto& table : g_vDataTables) {
                if (table.szTableName == szTable) {
                    lpTable = &table;
                    break;
                }
            }
            if (nullptr == lpTable) {
                return "{\"ok\":false,\"error\":\"Unknown data table\"}";
            }

            std::string szFilterLower = ToLower(szFilter);
            std::ostringstream oss;
            oss << "{\"ok\":true,\"table\":\"" << JsonEscape(szTable) << "\",\"items\":[";
            bool bFirst = true;
            size_t nEmitted = 0;
            constexpr size_t kMaxItems = 5000;
            for (const auto& szItem : lpTable->vszItemNames) {
                if (!szFilterLower.empty()) {
                    if (ToLower(szItem).find(szFilterLower) == std::string::npos) {
                        continue;
                    }
                }
                if (!bFirst) {
                    oss << ",";
                }
                bFirst = false;
                oss << "\"" << JsonEscape(szItem) << "\"";
                if (++nEmitted >= kMaxItems) {
                    break;
                }
            }
            oss << "],\"truncated\":" << (nEmitted >= kMaxItems ? "true" : "false") << "}";
            return oss.str();
        }

        std::string BuildClassesJson(const std::string& szFilter) {
            EnsureCacheLoaded();
            std::lock_guard<std::mutex> lock(g_CacheMutex);
            std::string szFilterLower = ToLower(szFilter);
            std::ostringstream oss;
            oss << "{\"ok\":true,\"classes\":[";
            bool bFirst = true;
            size_t nEmitted = 0;
            constexpr size_t kMaxClasses = 5000;
            for (const auto& szClass : g_vClassNames) {
                if (!szFilterLower.empty() &&
                    ToLower(szClass).find(szFilterLower) == std::string::npos) {
                    continue;
                }
                if (!bFirst) {
                    oss << ",";
                }
                bFirst = false;
                oss << "\"" << JsonEscape(szClass) << "\"";
                if (++nEmitted >= kMaxClasses) {
                    break;
                }
            }
            oss << "]}";
            return oss.str();
        }

        std::string BuildCheatsJson(void) {
            std::ostringstream oss;
            oss << "{\"ok\":true,\"cheats\":[";
            bool bFirst = true;
            for (const auto& cheat : g_CheatCatalog) {
                if (!bFirst) {
                    oss << ",";
                }
                bFirst = false;
                oss << "{\"id\":\"" << cheat.Id << "\",\"label\":\"" << JsonEscape(cheat.Label) << "\"}";
            }
            oss << "]}";
            return oss.str();
        }

        std::string HandleSpawn(const std::string& szBody) {
            if (!g_G2MOptions.bIsClientHost) {
                return JsonError(403, "Host authority required");
            }
            int32_t iPlayerId = ExtractJsonInt(szBody, "playerId", UnrealUtils::GetLocalPlayerId(true));
            std::string szItem = ExtractJsonString(szBody, "item");
            std::string szTable = ExtractJsonString(szBody, "table");
            int32_t iCount = ExtractJsonInt(szBody, "count", 1);
            if (szItem.empty()) {
                return JsonError(400, "Missing item");
            }
            if (szTable.empty()) {
                szTable = "Table_AllItems";
            }
            if (iCount < 1) {
                iCount = 1;
            }
            if (iCount > 999) {
                iCount = 999;
            }

            DisableGlobalOutput();
            Command::SubmitTypedCommand(
                Command::CommandId::CmdIdSpawnItem,
                new ItemSpawner::BufferParamsSpawnItem{
                    .iPlayerId = iPlayerId,
                    .szItemName = szItem,
                    .szDataTableName = szTable,
                    .iCount = iCount
                }
            );
            const bool bDone = Command::WaitForCommandBufferReady(8000);
            EnableGlobalOutput();
            if (!bDone) {
                return JsonError(504, "Spawn timed out waiting for game thread");
            }

            return JsonOk(
                "{\"ok\":true,\"spawned\":true,\"item\":\"" + JsonEscape(szItem) +
                "\",\"count\":" + std::to_string(iCount) + "}"
            );
        }

        std::string HandleCheat(const std::string& szBody) {
            if (!g_G2MOptions.bIsClientHost) {
                return JsonError(403, "Host authority required");
            }
            std::string szId = ExtractJsonString(szBody, "id");
            if (szId.empty()) {
                return JsonError(400, "Missing cheat id");
            }

            const CheatInfo* lpCheat = nullptr;
            for (const auto& cheat : g_CheatCatalog) {
                if (IEquals(cheat.Id, szId)) {
                    lpCheat = &cheat;
                    break;
                }
            }
            if (nullptr == lpCheat) {
                return JsonError(404, "Unknown cheat id");
            }

            auto* lpParams = new CheatManager::CheatManagerParams{
                .FunctionId = lpCheat->FunctionId,
                .FunctionParams = { 0, 0, 0, 0 }
            };
            lpParams->Param1 = lpCheat->DefaultParam1;

            if (lpCheat->FunctionId == CheatManager::CheatManagerFunctionId::ToggleGod) {
                lpParams->Param1 = reinterpret_cast<uint64_t>(
                    UnrealUtils::GetSurvivalPlayerCharacterById()
                );
            }

            DisableGlobalOutput();
            Command::SubmitTypedCommand(
                Command::CommandId::CmdIdCheatManagerExecute,
                lpParams
            );
            const bool bDone = Command::WaitForCommandBufferReady(8000);
            EnableGlobalOutput();
            if (!bDone) {
                return JsonError(504, "Cheat timed out waiting for game thread");
            }

            return JsonOk("{\"ok\":true,\"cheat\":\"" + JsonEscape(lpCheat->Id) + "\"}");
        }

        std::string HandleSummon(const std::string& szBody) {
            if (!g_G2MOptions.bIsClientHost) {
                return JsonError(403, "Host authority required");
            }
            std::string szClass = ExtractJsonString(szBody, "className");
            if (szClass.empty()) {
                szClass = ExtractJsonString(szBody, "class");
            }
            if (szClass.empty()) {
                return JsonError(400, "Missing className");
            }

            DisableGlobalOutput();
            CheatManager::Summon::SummonClass(szClass);
            const bool bDone = Command::WaitForCommandBufferReady(8000);
            EnableGlobalOutput();
            if (!bDone) {
                return JsonError(504, "Summon timed out waiting for game thread");
            }

            return JsonOk("{\"ok\":true,\"summoned\":\"" + JsonEscape(szClass) + "\"}");
        }

        std::string HandleSettings(const std::string& szBody) {
            std::string szKey = ToLower(ExtractJsonString(szBody, "key"));
            if (szKey.empty()) {
                return JsonError(400, "Missing key");
            }
            bool bValue = ExtractJsonBool(szBody, "value", false);

            if (szKey == "globalcheatmode") {
                ItemSpawner::GlobalCheatMode.store(bValue);
            } else if (szKey == "buildanywhere") {
                g_GameOptions.BuildAnywhere.store(bValue, std::memory_order_release);
            } else if (szKey == "handygnat") {
                g_GameOptions.GameStatics.HandyGnatForceEnable.store(bValue, std::memory_order_release);
                CheatManager::StaticCheats::ToggleHandyGnat(bValue);
            } else if (szKey == "autocompletebuildings") {
                g_GameOptions.GameStatics.AutoCompleteBuildings.store(bValue, std::memory_order_release);
                CheatManager::StaticCheats::ToggleAutoCompleteBuildings(bValue);
            } else if (szKey == "buildingintegrity") {
                g_GameOptions.GameStatics.BuildingIntegrity.store(bValue, std::memory_order_release);
                CheatManager::StaticCheats::ToggleBuildingIntegrity(bValue);
            } else {
                return JsonError(404, "Unknown setting key");
            }

            return JsonOk(BuildStatusJson());
        }

        std::string NormalizeFsPath(std::string sz) {
            for (char& c : sz) {
                if (c == '/') {
                    c = '\\';
                }
            }
            while (!sz.empty() && (sz.back() == '\\' || sz.back() == '/')) {
                sz.pop_back();
            }
            return sz;
        }

        std::string JoinFsPath(const std::string& szA, const std::string& szB) {
            if (szA.empty()) {
                return NormalizeFsPath(szB);
            }
            if (szB.empty()) {
                return NormalizeFsPath(szA);
            }
            return NormalizeFsPath(szA) + "\\" + NormalizeFsPath(szB);
        }

        bool UiRootLooksValid(const std::string& szRoot) {
            if (szRoot.empty()) {
                return false;
            }
            return CoreUtils::FileExists(JoinFsPath(szRoot, "index.html").c_str());
        }

        std::string GetOwnDllDirectory(void) {
            HMODULE hMod = nullptr;
            if (!GetModuleHandleExA(
                GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                reinterpret_cast<LPCSTR>(&GetOwnDllDirectory),
                &hMod
            )) {
                hMod = GetModuleHandleA("Grounded2Minimal.dll");
            }
            if (!hMod) {
                return {};
            }
            char szPath[MAX_PATH] = {};
            DWORD n = GetModuleFileNameA(hMod, szPath, MAX_PATH);
            if (n == 0 || n >= MAX_PATH) {
                return {};
            }
            std::string szFull(szPath, n);
            size_t slash = szFull.find_last_of("\\/");
            if (slash == std::string::npos) {
                return {};
            }
            return szFull.substr(0, slash);
        }

        std::string FindUiRootNear(const std::string& szStartDir) {
            if (szStartDir.empty()) {
                return {};
            }
            // Prefer packaged layout next to the DLL:
            //   Grounded2Minimal.dll
            //   remote-web\index.html
            // Also accept the repo layout while developing:
            //   <repo>\tools\remote-web\index.html
            const char* kRelativeCandidates[] = {
                "remote-web",
                "tools\\remote-web",
            };
            std::string szCur = NormalizeFsPath(szStartDir);
            for (int i = 0; i < 8 && !szCur.empty(); ++i) {
                for (const char* szRel : kRelativeCandidates) {
                    const std::string szCandidate = JoinFsPath(szCur, szRel);
                    if (UiRootLooksValid(szCandidate)) {
                        return szCandidate;
                    }
                }
                size_t slash = szCur.find_last_of("\\/");
                if (slash == std::string::npos) {
                    break;
                }
                szCur = szCur.substr(0, slash);
            }
            return {};
        }

        std::string ResolveUiRoot(void) {
            char szConfigured[MAX_PATH] = {};
            GetPrivateProfileStringA(
                "HttpRemote",
                "UiRoot",
                "",
                szConfigured,
                static_cast<DWORD>(sizeof(szConfigured)),
                kConfigFile
            );
            std::string szCfg = NormalizeFsPath(szConfigured);
            if (!szCfg.empty()) {
                // Relative paths are against the process CWD (game dir / inject CWD).
                if (szCfg.size() < 2 || szCfg[1] != ':') {
                    std::string szCwd;
                    if (CoreUtils::GetCurrentWorkingDirectory(szCwd)) {
                        szCfg = JoinFsPath(szCwd, szCfg);
                    }
                }
                if (UiRootLooksValid(szCfg)) {
                    return szCfg;
                }
                LogError("HttpRemote", "Configured UiRoot is invalid (missing index.html): " + szCfg);
            }

            std::string szFound = FindUiRootNear(GetOwnDllDirectory());
            if (!szFound.empty()) {
                return szFound;
            }

            std::string szCwd;
            if (CoreUtils::GetCurrentWorkingDirectory(szCwd)) {
                szFound = FindUiRootNear(szCwd);
                if (!szFound.empty()) {
                    return szFound;
                }
            }
            return {};
        }

        const char* GuessContentType(const std::string& szPath) {
            auto endsWith = [&](const char* ext) {
                const size_t n = std::strlen(ext);
                return szPath.size() >= n &&
                    IEquals(szPath.substr(szPath.size() - n), ext);
            };
            if (endsWith(".html") || endsWith(".htm")) return "text/html; charset=utf-8";
            if (endsWith(".js")) return "application/javascript; charset=utf-8";
            if (endsWith(".css")) return "text/css; charset=utf-8";
            if (endsWith(".json")) return "application/json; charset=utf-8";
            if (endsWith(".csv")) return "text/csv; charset=utf-8";
            if (endsWith(".png")) return "image/png";
            if (endsWith(".jpg") || endsWith(".jpeg")) return "image/jpeg";
            if (endsWith(".webp")) return "image/webp";
            if (endsWith(".svg")) return "image/svg+xml";
            if (endsWith(".ico")) return "image/x-icon";
            if (endsWith(".md")) return "text/markdown; charset=utf-8";
            if (endsWith(".map")) return "application/json";
            if (endsWith(".txt")) return "text/plain; charset=utf-8";
            return "application/octet-stream";
        }

        bool ReadFileBinary(const std::string& szPath, std::string& szOut) {
            std::ifstream file(szPath, std::ios::binary);
            if (!file) {
                return false;
            }
            file.seekg(0, std::ios::end);
            const std::streamoff len = file.tellg();
            if (len < 0) {
                return false;
            }
            file.seekg(0, std::ios::beg);
            szOut.assign(static_cast<size_t>(len), '\0');
            if (len > 0) {
                file.read(&szOut[0], static_cast<std::streamsize>(len));
                if (!file) {
                    return false;
                }
            }
            return true;
        }

        // Serves editable UI files from g_szUiRoot. Returns empty string if not applicable.
        std::string TryServeStaticUi(const std::string& szRoute) {
            if (g_szUiRoot.empty()) {
                return {};
            }
            if (szRoute.rfind("/api/", 0) == 0) {
                return {};
            }

            std::string szRel = UrlDecode(szRoute);
            if (szRel.empty() || szRel == "/") {
                szRel = "/index.html";
            }
            if (!szRel.empty() && szRel.front() == '/') {
                szRel.erase(szRel.begin());
            }
            // Path traversal guard.
            if (szRel.find("..") != std::string::npos) {
                return JsonError(400, "Invalid path");
            }
            for (char& c : szRel) {
                if (c == '/') {
                    c = '\\';
                }
            }

            const std::string szFull = JoinFsPath(g_szUiRoot, szRel);
            const std::string szRoot = NormalizeFsPath(g_szUiRoot);
            const std::string szNormFull = NormalizeFsPath(szFull);
            if (szNormFull != szRoot && szNormFull.rfind(szRoot + "\\", 0) != 0) {
                return JsonError(400, "Invalid path");
            }
            if (!CoreUtils::FileExists(szFull.c_str())) {
                return {};
            }

            std::string szBody;
            if (!ReadFileBinary(szFull, szBody)) {
                return JsonError(500, "Failed to read UI file");
            }
            return MakeHttpResponse(200, "OK", GuessContentType(szFull), szBody);
        }

        std::string GetFallbackIndexHtml(void) {
            return MakeHttpResponse(200, "OK", "text/html; charset=utf-8", RemoteUiHtml::kIndexHtml);
        }

        std::string BuildCatalogJson(void) {
            std::ostringstream oss;
            oss << "{\"ok\":true,\"items\":" << RemoteCatalogData::kItemMapJson
                << ",\"summons\":" << RemoteCatalogData::kSummonListJson << "}";
            return oss.str();
        }

        std::string Md5Hex(const std::string& szInput) {
            HCRYPTPROV hProv = 0;
            HCRYPTHASH hHash = 0;
            std::string szHex;
            if (!CryptAcquireContextW(&hProv, nullptr, nullptr, PROV_RSA_FULL, CRYPT_VERIFYCONTEXT)) {
                return {};
            }
            if (!CryptCreateHash(hProv, CALG_MD5, 0, 0, &hHash)) {
                CryptReleaseContext(hProv, 0);
                return {};
            }
            if (!CryptHashData(hHash, reinterpret_cast<const BYTE*>(szInput.data()), static_cast<DWORD>(szInput.size()), 0)) {
                CryptDestroyHash(hHash);
                CryptReleaseContext(hProv, 0);
                return {};
            }
            BYTE digest[16] = {};
            DWORD cb = sizeof(digest);
            if (CryptGetHashParam(hHash, HP_HASHVAL, digest, &cb, 0)) {
                char szBuf[33] = {};
                for (int i = 0; i < 16; ++i) {
                    sprintf_s(szBuf + (i * 2), 3, "%02x", digest[i]);
                }
                szHex = szBuf;
            }
            CryptDestroyHash(hHash);
            CryptReleaseContext(hProv, 0);
            return szHex;
        }

        std::string UrlEncodePathSegment(const std::string& szInput) {
            std::ostringstream oss;
            for (unsigned char c : szInput) {
                if (std::isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') {
                    oss << static_cast<char>(c);
                } else {
                    char szBuf[8];
                    sprintf_s(szBuf, "%%%02X", c);
                    oss << szBuf;
                }
            }
            return oss.str();
        }

        std::string StripParenthetical(std::string sz) {
            std::string szOut;
            bool bIn = false;
            for (char c : sz) {
                if (c == '(') { bIn = true; continue; }
                if (c == ')') { bIn = false; continue; }
                if (!bIn) { szOut.push_back(c); }
            }
            std::string szTrimmed;
            bool bSpace = false;
            for (char c : szOut) {
                if (c == ' ' || c == '\t') {
                    bSpace = true;
                    continue;
                }
                if (bSpace && !szTrimmed.empty()) {
                    szTrimmed.push_back(' ');
                }
                bSpace = false;
                szTrimmed.push_back(c);
            }
            return szTrimmed;
        }

        void PushUnique(std::vector<std::string>& v, const std::string& sz) {
            if (sz.empty()) {
                return;
            }
            if (std::find(v.begin(), v.end(), sz) == v.end()) {
                v.push_back(sz);
            }
        }

        std::string WikiAlias(const std::string& szLabel) {
            if (IEquals(szLabel, "Blueberry Chunk")) return "Berry Chunk";
            if (IEquals(szLabel, "Lingonberry Chunk")) return "Berry";
            if (IEquals(szLabel, "Ant")) return "Red Worker Ant";
            if (IEquals(szLabel, "Ant Club")) return "Red Ant Club";
            if (IEquals(szLabel, "Mite")) return "Lawn Mite";
            if (IEquals(szLabel, "Spider")) return "Orb Weaver";
            if (IEquals(szLabel, "Dew Drop (special)")) return "Dew Drop";
            if (IEquals(szLabel, "Subject V")) return "Infected Broodmother";
            if (IEquals(szLabel, "Wooly Aphid")) return "Aphid";
            if (IEquals(szLabel, "Termite Nymph") || IEquals(szLabel, "Termite")) return "Termite Worker";
            if (IEquals(szLabel, "Small Snail") || IEquals(szLabel, "Snail")) return "Garden Snail";
            if (IEquals(szLabel, "Centipede Mob")) return "Infected Larva";
            if (IEquals(szLabel, "Bombardier")) return "Bombardier Beetle";
            if (IEquals(szLabel, "Accessory Broodmother")) return "Broodmother Trinket";
            if (IEquals(szLabel, "Accessory Mantis")) return "Mantis Trinket";
            if (IEquals(szLabel, "Accessory Wasp Queen")) return "Wasp Queen Trinket";
            return {};
        }

        std::vector<std::string> WikiSearchQueries(const std::string& szLabel) {
            std::vector<std::string> vQueries;
            const std::string szClean = StripParenthetical(szLabel);
            PushUnique(vQueries, WikiAlias(szLabel));
            PushUnique(vQueries, WikiAlias(szClean));
            PushUnique(vQueries, szClean);
            PushUnique(vQueries, szLabel);

            const std::string szLower = ToLower(szClean);
            if (szLower.rfind("accessory ", 0) == 0 && szClean.size() > 10) {
                const std::string szRest = szClean.substr(10);
                PushUnique(vQueries, szRest + " Trinket");
                PushUnique(vQueries, szRest + " Charm");
                PushUnique(vQueries, szRest);
            }
            if (szLower.find("ant") != std::string::npos &&
                szLower.find("red") == std::string::npos &&
                szLower.find("black") == std::string::npos &&
                szLower.find("fire") == std::string::npos) {
                PushUnique(vQueries, "Red " + szClean);
            }
            return vQueries;
        }

        std::vector<std::string> WikiFileCandidates(const std::string& szLabel) {
            static const char* kExts[] = { ".png", ".jpg", ".jpeg", ".webp" };
            std::vector<std::string> vFiles;
            for (const auto& szName : WikiSearchQueries(szLabel)) {
                std::string szBase;
                for (char c : szName) {
                    szBase.push_back(c == ' ' ? '_' : c);
                }
                for (const char* szExt : kExts) {
                    PushUnique(vFiles, szBase + szExt);
                }
            }
            return vFiles;
        }

        bool FetchUrlToBuffer(
            const std::string& szUrl,
            std::string& szBodyOut,
            std::string& szContentTypeOut
        );

        int ScoreWikiFile(const std::string& szQuery, const std::string& szFileTitle) {
            std::string szName = szFileTitle;
            if (szName.rfind("File:", 0) == 0) {
                szName = szName.substr(5);
            }
            std::string szBase = szName;
            const size_t dot = szBase.find_last_of('.');
            if (dot != std::string::npos) {
                szBase = szBase.substr(0, dot);
            }
            for (char& c : szBase) {
                if (c == '_') {
                    c = ' ';
                }
            }
            const std::string szQ = ToLower(szQuery);
            const std::string szB = ToLower(szBase);
            if (szB == szQ) {
                return 100;
            }
            if (szB.rfind("icon ", 0) == 0 ||
                szB.rfind("gallery", 0) == 0 ||
                szB.rfind("creaturecard", 0) == 0 ||
                szB.rfind("stuffed ", 0) == 0 ||
                szB.rfind("orc ", 0) == 0 ||
                (!szB.empty() && szB[0] == '-')) {
                return -50;
            }
            int iScore = 0;
            if (szB.find(szQ) != std::string::npos) {
                iScore += 40;
            }
            std::string szPart;
            for (char c : szQ) {
                if (c == ' ') {
                    if (szPart.size() >= 3 && szB.find(szPart) != std::string::npos) {
                        iScore += 8;
                    }
                    szPart.clear();
                } else {
                    szPart.push_back(c);
                }
            }
            if (szPart.size() >= 3 && szB.find(szPart) != std::string::npos) {
                iScore += 8;
            }
            const std::string szLowerFile = ToLower(szName);
            if (szLowerFile.size() >= 4 &&
                (szLowerFile.compare(szLowerFile.size() - 4, 4, ".png") == 0 ||
                 szLowerFile.compare(szLowerFile.size() - 5, 5, ".webp") == 0)) {
                iScore += 5;
            }
            return iScore;
        }

        std::vector<std::string> SearchWikiFiles(const std::string& szQuery) {
            std::vector<std::string> vFiles;
            const std::string szApi =
                "https://grounded.fandom.com/api.php?action=query&list=search&srnamespace=6&srlimit=12&format=json&srsearch=" +
                UrlEncodePathSegment(szQuery);

            std::string szJson;
            std::string szType;
            if (!FetchUrlToBuffer(szApi, szJson, szType)) {
                return vFiles;
            }

            struct Ranked {
                std::string szFile;
                int iScore;
            };
            std::vector<Ranked> vRanked;

            size_t pos = 0;
            while ((pos = szJson.find("\"title\":\"File:", pos)) != std::string::npos) {
                pos += 14; // after File:
                size_t end = szJson.find('"', pos);
                if (end == std::string::npos) {
                    break;
                }
                std::string szFile = szJson.substr(pos, end - pos);
                // Unescape very common JSON sequences
                size_t u = 0;
                while ((u = szFile.find("\\u", u)) != std::string::npos && u + 5 < szFile.size()) {
                    szFile.replace(u, 6, " ");
                }
                for (size_t i = 0; i < szFile.size();) {
                    if (szFile[i] == '\\' && i + 1 < szFile.size()) {
                        szFile.erase(i, 1);
                    } else {
                        ++i;
                    }
                }
                const std::string szLower = ToLower(szFile);
                if (!(szLower.size() >= 4 &&
                    (szLower.compare(szLower.size() - 4, 4, ".png") == 0 ||
                     szLower.compare(szLower.size() - 4, 4, ".jpg") == 0 ||
                     szLower.compare(szLower.size() - 5, 5, ".jpeg") == 0 ||
                     szLower.compare(szLower.size() - 5, 5, ".webp") == 0))) {
                    pos = end;
                    continue;
                }
                const int iScore = ScoreWikiFile(szQuery, "File:" + szFile);
                if (iScore >= 20) {
                    vRanked.push_back({ szFile, iScore });
                }
                pos = end;
            }

            std::sort(vRanked.begin(), vRanked.end(), [](const Ranked& a, const Ranked& b) {
                return a.iScore > b.iScore;
            });
            for (const auto& item : vRanked) {
                PushUnique(vFiles, item.szFile);
            }
            return vFiles;
        }

        std::string BuildWikiCdnUrl(const std::string& szFilename) {
            const std::string szHash = Md5Hex(szFilename);
            if (szHash.size() < 2) {
                return {};
            }
            return "https://static.wikia.nocookie.net/grounded9429/images/" +
                szHash.substr(0, 1) + "/" + szHash.substr(0, 2) + "/" +
                UrlEncodePathSegment(szFilename) + "/revision/latest";
        }

        bool FetchUrlToBuffer(
            const std::string& szUrl,
            std::string& szBodyOut,
            std::string& szContentTypeOut
        ) {
            szBodyOut.clear();
            szContentTypeOut = "application/octet-stream";

            HINTERNET hSession = InternetOpenA(
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
                "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
                INTERNET_OPEN_TYPE_PRECONFIG,
                nullptr,
                nullptr,
                0
            );
            if (nullptr == hSession) {
                return false;
            }

            // Keep icon fetches snappy so they cannot starve spawn/summon API calls.
            DWORD dwTimeoutMs = 2000;
            InternetSetOptionA(hSession, INTERNET_OPTION_CONNECT_TIMEOUT, &dwTimeoutMs, sizeof(dwTimeoutMs));
            InternetSetOptionA(hSession, INTERNET_OPTION_SEND_TIMEOUT, &dwTimeoutMs, sizeof(dwTimeoutMs));
            InternetSetOptionA(hSession, INTERNET_OPTION_RECEIVE_TIMEOUT, &dwTimeoutMs, sizeof(dwTimeoutMs));

            // Wikia CDN requires a fandom.com Referer or it hotlink-blocks (404/403).
            const char* szHeaders =
                "Referer: https://grounded.fandom.com/\r\n"
                "Accept: image/avif,image/webp,image/apng,image/*,*/*;q=0.8\r\n";

            HINTERNET hUrl = InternetOpenUrlA(
                hSession,
                szUrl.c_str(),
                szHeaders,
                static_cast<DWORD>(strlen(szHeaders)),
                INTERNET_FLAG_RELOAD | INTERNET_FLAG_NO_CACHE_WRITE | INTERNET_FLAG_NO_UI |
                    INTERNET_FLAG_NO_COOKIES,
                0
            );
            if (nullptr == hUrl) {
                InternetCloseHandle(hSession);
                return false;
            }

            DWORD dwStatus = 0;
            DWORD dwStatusSize = sizeof(dwStatus);
            if (HttpQueryInfoA(hUrl, HTTP_QUERY_STATUS_CODE | HTTP_QUERY_FLAG_NUMBER, &dwStatus, &dwStatusSize, nullptr)) {
                if (dwStatus < 200 || dwStatus >= 300) {
                    InternetCloseHandle(hUrl);
                    InternetCloseHandle(hSession);
                    return false;
                }
            }

            char szType[128] = {};
            DWORD dwTypeSize = sizeof(szType);
            if (HttpQueryInfoA(hUrl, HTTP_QUERY_CONTENT_TYPE, szType, &dwTypeSize, nullptr) && szType[0] != '\0') {
                szContentTypeOut = szType;
            }

            char buffer[4096];
            DWORD dwRead = 0;
            while (InternetReadFile(hUrl, buffer, sizeof(buffer), &dwRead) && dwRead > 0) {
                szBodyOut.append(buffer, buffer + dwRead);
                dwRead = 0;
                if (szBodyOut.size() > 2 * 1024 * 1024) {
                    break;
                }
            }

            InternetCloseHandle(hUrl);
            InternetCloseHandle(hSession);
            return szBodyOut.size() > 64;
        }

        std::string MakeBinaryHttpResponse(
            int iStatus,
            const char* szStatusText,
            const std::string& szContentType,
            const std::string& szBody
        ) {
            std::ostringstream oss;
            oss << "HTTP/1.1 " << iStatus << " " << szStatusText << "\r\n"
                << "Content-Type: " << szContentType << "\r\n"
                << "Content-Length: " << szBody.size() << "\r\n"
                << "Connection: close\r\n"
                << "Access-Control-Allow-Origin: *\r\n"
                << "Cache-Control: public, max-age=86400\r\n"
                << "\r\n";
            std::string szResponse = oss.str();
            szResponse.append(szBody);
            return szResponse;
        }

        std::string MakeMissingIconResponse(void) {
            // Tiny transparent PNG — avoids browser console 404 spam for missing wiki art.
            static const unsigned char kEmptyPng[] = {
                0x89,0x50,0x4E,0x47,0x0D,0x0A,0x1A,0x0A,0x00,0x00,0x00,0x0D,0x49,0x48,0x44,0x52,
                0x00,0x00,0x00,0x01,0x00,0x00,0x00,0x01,0x08,0x06,0x00,0x00,0x00,0x1F,0x15,0xC4,
                0x89,0x00,0x00,0x00,0x0A,0x49,0x44,0x41,0x54,0x78,0x9C,0x63,0x00,0x01,0x00,0x00,
                0x05,0x00,0x01,0x0D,0x0A,0x2D,0xB4,0x00,0x00,0x00,0x00,0x49,0x45,0x4E,0x44,0xAE,
                0x42,0x60,0x82
            };
            std::ostringstream oss;
            oss << "HTTP/1.1 200 OK\r\n"
                << "Content-Type: image/png\r\n"
                << "Content-Length: " << sizeof(kEmptyPng) << "\r\n"
                << "Connection: close\r\n"
                << "Access-Control-Allow-Origin: *\r\n"
                << "Cache-Control: public, max-age=300\r\n"
                << "X-G2M-Icon: missing\r\n"
                << "\r\n";
            std::string szResponse = oss.str();
            szResponse.append(reinterpret_cast<const char*>(kEmptyPng), sizeof(kEmptyPng));
            return szResponse;
        }

        std::string LookupIconMapValue(const std::string& szId) {
            if (szId.empty()) {
                return {};
            }
            // Exact key match inside compact {"ClassName":"ICO_Foo.png"|url,...}
            const std::string szNeedle = "\"" + szId + "\":\"";
            const char* szJson = RemoteCatalogData::kIconByIdJson;
            const char* p = std::strstr(szJson, szNeedle.c_str());
            if (p == nullptr) {
                return {};
            }
            p += szNeedle.size();
            const char* pEnd = std::strchr(p, '"');
            if (pEnd == nullptr || pEnd <= p) {
                return {};
            }
            return std::string(p, static_cast<size_t>(pEnd - p));
        }

        std::string BuildWikiGgImageUrl(const std::string& szLabel) {
            if (szLabel.empty()) {
                return {};
            }
            std::string szFile;
            for (char c : StripParenthetical(szLabel)) {
                if (c == ' ') {
                    szFile.push_back('_');
                } else if (c != '"' && c != '\'' && c != '?') {
                    szFile.push_back(c);
                }
            }
            if (szFile.empty()) {
                return {};
            }
            // grounded.wiki.gg serves /images/<File>.png for most item icons.
            return "https://grounded.wiki.gg/images/" + UrlEncodePathSegment(szFile + ".png");
        }

        std::string HandleWikiIcon(const std::string& szLabel, const std::string& szId) {
            const std::string szCacheKey = !szId.empty() ? ("id:" + szId) : ("name:" + szLabel);
            if (szCacheKey == "id:" || szCacheKey == "name:") {
                return MakeMissingIconResponse();
            }

            {
                std::lock_guard<std::mutex> lock(g_WikiIconMutex);
                auto it = g_WikiIconCache.find(szCacheKey);
                if (it != g_WikiIconCache.end()) {
                    if (it->second.bMissing) {
                        return MakeMissingIconResponse();
                    }
                    return MakeBinaryHttpResponse(
                        200,
                        "OK",
                        it->second.szContentType,
                        it->second.szBody
                    );
                }
            }

            auto cacheAndReturn = [&](bool bOk, const std::string& szType, const std::string& szBody) -> std::string {
                {
                    std::lock_guard<std::mutex> lock(g_WikiIconMutex);
                    if (bOk) {
                        g_WikiIconCache[szCacheKey] = WikiIconCacheEntry{ false, szType, szBody };
                    } else {
                        g_WikiIconCache[szCacheKey] = WikiIconCacheEntry{ true, {}, {} };
                    }
                }
                if (!bOk) {
                    return MakeMissingIconResponse();
                }
                return MakeBinaryHttpResponse(200, "OK", szType, szBody);
            };

            // Mapped icon: full URL, or MetaForge filename.
            const std::string szMapped = LookupIconMapValue(szId);
            if (!szMapped.empty()) {
                std::string szUrl;
                if (szMapped.rfind("http://", 0) == 0 || szMapped.rfind("https://", 0) == 0) {
                    szUrl = szMapped;
                } else {
                    szUrl = "https://static.metaforge.app/grounded2/icons/items/" +
                        UrlEncodePathSegment(szMapped);
                }
                std::string szBody;
                std::string szType;
                if (FetchUrlToBuffer(szUrl, szBody, szType)) {
                    return cacheAndReturn(true, szType, szBody);
                }
            }

            // grounded.wiki.gg direct image path from friendly name.
            if (!szLabel.empty()) {
                std::string szBody;
                std::string szType;
                const std::string szWikiGg = BuildWikiGgImageUrl(szLabel);
                if (FetchUrlToBuffer(szWikiGg, szBody, szType)) {
                    return cacheAndReturn(true, szType, szBody);
                }
            }

            // Fallback: Fandom CDN filename guesses from the friendly label.
            if (!szLabel.empty()) {
                auto vFiles = WikiFileCandidates(szLabel);
                constexpr size_t kMaxTries = 4;
                for (size_t i = 0; i < vFiles.size() && i < kMaxTries; ++i) {
                    const std::string szUrl = BuildWikiCdnUrl(vFiles[i]);
                    if (szUrl.empty()) {
                        continue;
                    }
                    std::string szBody;
                    std::string szType;
                    if (FetchUrlToBuffer(szUrl, szBody, szType)) {
                        return cacheAndReturn(true, szType, szBody);
                    }
                }
            }

            return cacheAndReturn(false, {}, {});
        }

        std::string HandleRequest(const std::string& szRequest) {
            size_t lineEnd = szRequest.find("\r\n");
            if (lineEnd == std::string::npos) {
                return JsonError(400, "Malformed request");
            }
            std::string szRequestLine = szRequest.substr(0, lineEnd);
            std::string szHeaders = szRequest.substr(lineEnd + 2);
            std::string szBody;
            size_t headerEnd = szRequest.find("\r\n\r\n");
            if (headerEnd != std::string::npos) {
                szHeaders = szRequest.substr(lineEnd + 2, headerEnd - (lineEnd + 2));
                szBody = szRequest.substr(headerEnd + 4);
            }

            std::istringstream iss(szRequestLine);
            std::string szMethod, szPath, szVersion;
            iss >> szMethod >> szPath >> szVersion;
            if (szMethod.empty() || szPath.empty()) {
                return JsonError(400, "Malformed request line");
            }

            if (szMethod == "OPTIONS") {
                return MakeHttpResponse(204, "No Content", "text/plain", "");
            }

            const std::string szRoute = StripQuery(szPath);

            // Static UI (tools/remote-web) — no token required; API routes enforce auth.
            if (szMethod == "GET" || szMethod == "HEAD") {
                std::string szStatic = TryServeStaticUi(szRoute);
                if (!szStatic.empty()) {
                    if (szMethod == "HEAD") {
                        // Drop body for HEAD while keeping headers/length.
                        size_t hdrEnd = szStatic.find("\r\n\r\n");
                        if (hdrEnd != std::string::npos) {
                            return szStatic.substr(0, hdrEnd + 4);
                        }
                    }
                    return szStatic;
                }
                if (szMethod == "GET" && (szRoute == "/" || szRoute == "/index.html")) {
                    return GetFallbackIndexHtml();
                }
            }

            if (szRoute.rfind("/api/", 0) == 0 && !IsAuthorized(szPath, szHeaders)) {
                return JsonError(401, "Unauthorized");
            }

            try {
                if (szMethod == "GET" && szRoute == "/api/status") {
                    return JsonOk(BuildStatusJson());
                }
                if (szMethod == "GET" && szRoute == "/api/players") {
                    return JsonOk(BuildPlayersJson());
                }
                if (szMethod == "GET" && szRoute == "/api/tables") {
                    return JsonOk(BuildTablesJson());
                }
                if (szMethod == "GET" && szRoute == "/api/items") {
                    std::string szTable = GetQueryParam(szPath, "table");
                    if (szTable.empty()) {
                        szTable = "Table_AllItems";
                    }
                    std::string szFilter = GetQueryParam(szPath, "q");
                    return JsonOk(BuildItemsJson(szTable, szFilter));
                }
                if (szMethod == "GET" && szRoute == "/api/classes") {
                    return JsonOk(BuildClassesJson(GetQueryParam(szPath, "q")));
                }
                if (szMethod == "GET" && szRoute == "/api/cheats") {
                    return JsonOk(BuildCheatsJson());
                }
                if (szMethod == "GET" && szRoute == "/api/catalog") {
                    return JsonOk(BuildCatalogJson());
                }
                if (szMethod == "GET" && szRoute == "/api/wiki-icon") {
                    return HandleWikiIcon(
                        GetQueryParam(szPath, "name"),
                        GetQueryParam(szPath, "id")
                    );
                }
                if (szMethod == "POST" && szRoute == "/api/spawn") {
                    return HandleSpawn(szBody);
                }
                if (szMethod == "POST" && szRoute == "/api/cheat") {
                    return HandleCheat(szBody);
                }
                if (szMethod == "POST" && szRoute == "/api/summon") {
                    return HandleSummon(szBody);
                }
                if (szMethod == "POST" && szRoute == "/api/settings") {
                    return HandleSettings(szBody);
                }
            } catch (const std::exception& ex) {
                return JsonError(500, ex.what());
            } catch (...) {
                return JsonError(500, "Internal error");
            }

            return JsonError(404, "Not found");
        }

        bool RecvRequest(SOCKET client, std::string& szOut) {
            szOut.clear();
            char buffer[4096];
            int iContentLength = -1;
            size_t headerEnd = std::string::npos;

            while (true) {
                int n = recv(client, buffer, sizeof(buffer), 0);
                if (n <= 0) {
                    return !szOut.empty();
                }
                szOut.append(buffer, buffer + n);

                if (headerEnd == std::string::npos) {
                    headerEnd = szOut.find("\r\n\r\n");
                    if (headerEnd != std::string::npos) {
                        std::string szHeaders = szOut.substr(0, headerEnd);
                        std::string szClValue = GetHeaderValue(szHeaders, "Content-Length");
                        if (!szClValue.empty()) {
                            iContentLength = atoi(szClValue.c_str());
                        } else {
                            iContentLength = 0;
                        }
                    }
                }

                if (headerEnd != std::string::npos) {
                    size_t bodySize = szOut.size() - (headerEnd + 4);
                    if (iContentLength <= 0 || bodySize >= static_cast<size_t>(iContentLength)) {
                        return true;
                    }
                }

                if (szOut.size() > 1024 * 1024) {
                    return false;
                }
            }
        }

        void ServerLoop(void) {
            LogMessage("HttpRemote", "HTTP remote server thread started");

            while (!g_bStopRequested.load()) {
                fd_set readSet;
                FD_ZERO(&readSet);
                FD_SET(g_ListenSocket, &readSet);
                timeval tv{};
                tv.tv_sec = 0;
                tv.tv_usec = 250000;

                int sel = select(0, &readSet, nullptr, nullptr, &tv);
                if (sel == SOCKET_ERROR) {
                    LogError("HttpRemote", "select() failed");
                    break;
                }
                if (sel == 0) {
                    continue;
                }

                sockaddr_in clientAddr{};
                int addrLen = sizeof(clientAddr);
                SOCKET client = accept(g_ListenSocket, reinterpret_cast<sockaddr*>(&clientAddr), &addrLen);
                if (client == INVALID_SOCKET) {
                    continue;
                }

                // Handle each request on its own thread so wiki-icon fetches cannot
                // block spawn / summon / cheat API calls.
                std::thread([client]() {
                    std::string szRequest;
                    if (RecvRequest(client, szRequest)) {
                        std::string szResponse = HandleRequest(szRequest);
                        const char* p = szResponse.data();
                        size_t remaining = szResponse.size();
                        while (remaining > 0) {
                            const int n = send(
                                client,
                                p,
                                static_cast<int>((std::min)(remaining, static_cast<size_t>(INT_MAX))),
                                0
                            );
                            if (n <= 0) {
                                break;
                            }
                            p += n;
                            remaining -= static_cast<size_t>(n);
                        }
                    }
                    closesocket(client);
                }).detach();
            }

            g_bRunning.store(false);
            LogMessage("HttpRemote", "HTTP remote server thread stopped");
        }

        bool ReadConfigEnabled(uint16_t* lpuPortOut) {
            char szEnabled[16] = {};
            GetPrivateProfileStringA(
                "HttpRemote",
                "Enabled",
                "1",
                szEnabled,
                static_cast<DWORD>(sizeof(szEnabled)),
                kConfigFile
            );

            int iPort = GetPrivateProfileIntA("HttpRemote", "Port", kDefaultPort, kConfigFile);
            if (iPort <= 0 || iPort > 65535) {
                iPort = kDefaultPort;
            }
            *lpuPortOut = static_cast<uint16_t>(iPort);

            std::string sz = ToLower(szEnabled);
            return !(sz == "0" || sz == "false" || sz == "off" || sz == "no");
        }

        void WriteDefaultConfigKeys(void) {
            char szExisting[16] = {};
            GetPrivateProfileStringA(
                "HttpRemote",
                "Enabled",
                "",
                szExisting,
                static_cast<DWORD>(sizeof(szExisting)),
                kConfigFile
            );
            if (szExisting[0] == '\0') {
                WritePrivateProfileStringA("HttpRemote", "Enabled", "1", kConfigFile);
            }

            int iExistingPort = GetPrivateProfileIntA("HttpRemote", "Port", -1, kConfigFile);
            if (iExistingPort < 0) {
                WritePrivateProfileStringA(
                    "HttpRemote",
                    "Port",
                    std::to_string(kDefaultPort).c_str(),
                    kConfigFile
                );
            }

            char szUiRootExisting[32] = {};
            GetPrivateProfileStringA(
                "HttpRemote",
                "UiRoot",
                "__MISSING__",
                szUiRootExisting,
                static_cast<DWORD>(sizeof(szUiRootExisting)),
                kConfigFile
            );
            // Only seed the key when missing entirely.
            if (std::strcmp(szUiRootExisting, "__MISSING__") == 0) {
                WritePrivateProfileStringA("HttpRemote", "UiRoot", "", kConfigFile);
            }
        }
    } // namespace

    bool Initialize(void) {
        if (g_bRunning.load()) {
            return true;
        }

        WriteDefaultConfigKeys();

        uint16_t uPort = kDefaultPort;
        if (!ReadConfigEnabled(&uPort)) {
            LogMessage("HttpRemote", "HTTP remote disabled in G2MinimalConfig.ini ([HttpRemote] Enabled=0)");
            return true;
        }
        g_uPort = uPort;
        g_szAccessToken = GenerateToken();
        g_szUiRoot = ResolveUiRoot();
        if (!g_szUiRoot.empty()) {
            LogMessage("HttpRemote", "Serving Web UI from: " + g_szUiRoot);
        } else {
            LogError(
                "HttpRemote",
                "UI folder not found. Expected remote-web\\index.html next to Grounded2Minimal.dll "
                "(or <repo>\\tools\\remote-web while developing). Falling back to API info page."
            );
        }

        WSADATA wsaData{};
        if (WSAStartup(MAKEWORD(2, 2), &wsaData) != 0) {
            LogError("HttpRemote", "WSAStartup failed");
            return false;
        }

        g_ListenSocket = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
        if (g_ListenSocket == INVALID_SOCKET) {
            LogError("HttpRemote", "socket() failed");
            WSACleanup();
            return false;
        }

        BOOL bReuse = TRUE;
        setsockopt(g_ListenSocket, SOL_SOCKET, SO_REUSEADDR, reinterpret_cast<const char*>(&bReuse), sizeof(bReuse));

        sockaddr_in addr{};
        addr.sin_family = AF_INET;
        addr.sin_port = htons(g_uPort);
        addr.sin_addr.s_addr = htonl(INADDR_ANY);

        if (bind(g_ListenSocket, reinterpret_cast<sockaddr*>(&addr), sizeof(addr)) == SOCKET_ERROR) {
            LogError("HttpRemote", "bind() failed on port " + std::to_string(g_uPort));
            closesocket(g_ListenSocket);
            g_ListenSocket = INVALID_SOCKET;
            WSACleanup();
            return false;
        }

        if (listen(g_ListenSocket, SOMAXCONN) == SOCKET_ERROR) {
            LogError("HttpRemote", "listen() failed");
            closesocket(g_ListenSocket);
            g_ListenSocket = INVALID_SOCKET;
            WSACleanup();
            return false;
        }

        g_bStopRequested.store(false);
        g_bRunning.store(true);
        g_ServerThread = std::thread(ServerLoop);

        auto vIps = GetLanIpv4Addresses();
        const std::string szPreferredIp = PickPreferredLanIp(vIps);
        const std::string szQrHost = !szPreferredIp.empty() ? szPreferredIp : "127.0.0.1";
        const std::string szRemoteUrl =
            "http://" + szQrHost + ":" + std::to_string(g_uPort) + "/?t=" + g_szAccessToken;

        LogMessage("HttpRemote", "================================================");
        LogMessage("HttpRemote", "Phone / LAN remote UI is ready");
        LogMessage("HttpRemote", "Access token: " + g_szAccessToken);
        LogMessage("HttpRemote", "Open on phone (same Wi-Fi): " + szRemoteUrl);
        if (!vIps.empty()) {
            for (const auto& szIp : vIps) {
                if (szIp == szQrHost) {
                    continue;
                }
                LogMessage(
                    "HttpRemote",
                    "Also available: http://" + szIp + ":" +
                    std::to_string(g_uPort) + "/?t=" + g_szAccessToken
                );
            }
        }
        LogMessage(
            "HttpRemote",
            "Disable via G2MinimalConfig.ini -> [HttpRemote] Enabled=0"
        );
        LogMessage("HttpRemote", "================================================");

        return true;
    }

    void Stop(void) {
        if (!g_bRunning.load() && g_ListenSocket == INVALID_SOCKET) {
            return;
        }

        g_bStopRequested.store(true);
        if (g_ListenSocket != INVALID_SOCKET) {
            closesocket(g_ListenSocket);
            g_ListenSocket = INVALID_SOCKET;
        }
        if (g_ServerThread.joinable()) {
            g_ServerThread.join();
        }
        WSACleanup();
        g_bRunning.store(false);
        LogMessage("HttpRemote", "HTTP remote stopped");
    }

    bool IsRunning(void) {
        return g_bRunning.load();
    }
}
