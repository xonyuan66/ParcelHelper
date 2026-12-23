import SwiftUI
import WidgetKit
import AppIntents
import Combine
import UIKit
import CoreImage.CIFilterBuiltins
import UserNotifications
import WebKit

// Native Settings implementation. The original Scripting-only auth and live-code
// retrieval APIs are not reproduced; this code never fabricates login success.
private enum NativeSettingsUI {
    static let background = Color(uiColor: .systemGroupedBackground)
    static let brand = Color(red: 0.42, green: 0.36, blue: 0.82)
}

struct ProfileSettingsPage: View {
    @EnvironmentObject private var store: ParcelStore
    @State private var nickname = ""
    @AppStorage("native.profile.avatar") private var avatar = "person.crop.circle.fill"
    @State private var saved = false
    var body: some View {
        Form {
            Section {
                HStack {
                    Spacer()
                    VStack(spacing: 10) {
                        Image(systemName: avatar)
                            .font(.system(size: 48, weight: .regular))
                            .foregroundStyle(.white)
                            .frame(width: 94, height: 94)
                            .background(AppTheme.accent, in: Circle())
                    }
                    Spacer()
                }.padding(.vertical, 12)
                Picker("澶村儚鏍峰紡", selection: $avatar) {
                    Label("榛樿", systemImage: "person.crop.circle.fill").tag("person.crop.circle.fill")
                    Label("鍖呰９", systemImage: "shippingbox.circle.fill").tag("shippingbox.circle.fill")
                    Label("绗戣劯", systemImage: "face.smiling.fill").tag("face.smiling.fill")
                }
                TextField("鏄电О", text: $nickname)
                    .textInputAutocapitalization(.never)
                    .onSubmit(save)
                Button("淇濆瓨璧勬枡", action: save).disabled(nickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if saved { Label("宸蹭繚瀛樺埌鏈満", systemImage: "checkmark.circle.fill").foregroundStyle(.green) }
            } header: { Text("璧勬枡") }
            Section("鏁版嵁") {
                LabeledContent("鍖呰９鎬绘暟", value: String(store.snapshot.parcels.count))
                LabeledContent("椹跨珯鏁伴噺", value: String(store.snapshot.stations.count))
            }
        }
        .navigationTitle("涓汉璧勬枡")
        .onAppear { nickname = store.snapshot.preferences.nickName }
    }
    private func save() {
        let v = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !v.isEmpty else { return }
        store.changePreferences { $0.nickName = v }
        saved = true
    }
}

struct PlatformImportHubPage: View {
    var body: some View { PlatformsHome().navigationTitle("骞冲彴鐗╂祦瀵煎叆") }
}

struct ShortcutsSettingsPage: View {
    @AppStorage("native.clipboard.autoRecognize") private var autoRecognizeClipboard = true

    var body: some View {
        Form {
            Section("绯荤粺蹇嵎鎸囦护") {
                ShortcutsLink().shortcutsLinkStyle(.automatic)
                Toggle("鎵撳紑 App 鏃惰瘑鍒壀璐存澘", isOn: $autoRecognizeClipboard)
                Text("澶嶅埗鍙栦欢鐭俊鎴?SF銆乑T銆丣T 绛夊揩閫掕繍鍗曞彿锛屾墦寮€ App 鍚庡彲纭瀵煎叆锛涗笉浼氳嚜鍔ㄦ坊鍔犮€?)
                    .font(.footnote).foregroundStyle(.secondary)
                ShareLink(item: "鍖呰９鍔╂墜鏀寔澶嶅埗鐗╂祦鐭俊鎴栬鍗曟枃瀛楋紝鐒跺悗鍦ㄥ寘瑁归〉闈腑閫夋嫨骞冲彴鐗╂祦瀵煎叆銆?) {
                    Label("鍒嗕韩瀵煎叆璇存槑", systemImage: "square.and.arrow.up")
                }
            }
            Section("鐭俊鑷姩鍖?) {
                Text("鍦ㄣ€屽揩鎹锋寚浠?鈫?鑷姩鍖?鈫?淇℃伅銆嶈缃Е鍙戞潯浠讹紝娣诲姞銆屽寘瑁瑰姪鎵嬄峰鍏ュ揩閫掓枃瀛椼€嶅姩浣溿€?)
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("蹇嵎鎸囦护涓庤嚜鍔ㄥ寲")
    }
}

// Faithful native port of ui/identity.tsx: separate Taobao, Cainiao and PDD
// dynamic identity codes. No manually fabricated identity codes.
private enum IdentityRoute: Hashable, Identifiable {
    case accounts
    case code(String)
    var id: String {
        switch self {
        case .accounts: return "accounts"
        case .code(let value): return "code-" + value
        }
    }
}

struct IdentitySettingsPage: View {
    @AppStorage("native.id.taobao.enabled") private var taobao = true
    @AppStorage("native.id.cainiao.enabled") private var cainiao = true
    @AppStorage("native.id.pdd.enabled") private var pdd = false
    @AppStorage("native.id.jd.enabled") private var jd = true
    @State private var hasSession: [String: Bool] = [:]
    @State private var alert: String?
    @State private var destination: IdentityRoute?

    var body: some View {
        Form {
            Section {
                row("娣樺疂", "taobao", enabled: $taobao)
                row("鑿滈笩", "cainiao", enabled: $cainiao)
                row("鎷煎澶?, "pdd", enabled: $pdd)
                row("浜笢", "jd", enabled: $jd)
            } header: { Text("蹇嵎鍏ュ彛璁剧疆") } footer: {
                Text("杩欓噷鍙鐞嗛椤佃韩浠界爜蹇嵎鍏ュ彛锛屼笉褰卞搷鍙栦欢鍒楄〃銆傜櫥褰曠粺涓€鍦ㄣ€岃缃?鈫?璐﹀彿鎺堟潈銆嶆搷浣滐紱鍏抽棴鍏ュ彛涓嶄細瑙ｉ櫎鎺堟潈銆?)
            }
            Section {
                Button {
                    destination = .accounts
                } label: {
                    Label("璐﹀彿鎺堟潈", systemImage: "person.badge.key")
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .navigationTitle("韬唤鐮佽缃?)
        .navigationDestination(item: $destination) { selected in
            switch selected {
            case .accounts:
                PlatformAccountsPage()
            case .code(let id):
                if id == "jd" {
                    JDIdentityPage()
                } else {
                    IdentityDetailPage(
                        title: id == "pdd" ? "鎷煎澶? : id == "cainiao" ? "鑿滈笩" : "娣樺疂",
                        platform: id
                    )
                }
            }
        }
        .task { await checkLogin() }
        .onAppear { Task { await checkLogin() } }
        .alert("韬唤鐮?, isPresented: Binding(
            get: { alert != nil },
            set: { if !$0 { alert = nil } }
        )) {
            Button("纭畾") { alert = nil }
        } message: { Text(alert ?? "") }
    }

    private func row(_ name: String, _ id: String, enabled: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image("brand_" + id)
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: 38, height: 38)
                .clipShape(Circle())
            Button {
                destination = .code(id)
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(.body).foregroundStyle(.primary)
                    Text(hasSession[id] == true
                         ? "宸叉巿鏉?路 鍔ㄦ€佸彇浠剁爜"
                         : "鏈巿鏉?路 璇峰墠寰€璐﹀彿鎺堟潈")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Toggle("鏄剧ず", isOn: Binding(
                get: { enabled.wrappedValue },
                set: { value in
                    if value && hasSession[id] != true {
                        alert = "璇峰厛鍦ㄣ€岃处鍙锋巿鏉冦€嶄腑鐧诲綍" +
                            (id == "pdd" ? "鎷煎澶? : id == "cainiao" ? "鑿滈笩" :
                              id == "jd" ? "浜笢" : "娣樺疂")
                    } else {
                        enabled.wrappedValue = value
                    }
                }
            ))
            .labelsHidden()
        }
        .padding(.vertical, 6)
    }

    private func checkLogin() async {
        for platform in ["taobao", "cainiao", "pdd"] {
            hasSession[platform] = await NativeParcelSync.hasIdentitySession(platform)
        }
        hasSession["jd"] = await ParcelAccounts.hasSession(
            "jd", accountID: ParcelAccounts.activeID(for: "jd"))
    }
}

private enum IdentityPresentation: String, Identifiable {
    case qr, barcode
    var id: String { rawValue }
}

struct IdentityDetailPage: View {
    let title: String
    let platform: String
    @Environment(\.scenePhase) private var scenePhase
    @State private var identity: NativeParcelSync.IdentityResult?
    @State private var identityAccountID = ""
    @State private var now = Date()
    @State private var fetching = false
    @State private var authorized = false
    @State private var failure: String?
    @State private var fullScreen: IdentityPresentation?
    @State private var nextAttempt = Date.distantPast
    @State private var notice: String?
    @State private var cainiaoOfficialFallback = false
    @State private var officialRefresh = 0
    @State private var identityGeneration = 0
    @State private var officialPhase: CainiaoIdentityPhase = .loading
    @State private var cainiaoCertificationUnavailable = false
    private let blue = Color(red: 0.19, green: 0.49, blue: 0.96)
    private var validCode: String? {
        guard let identity, identity.expiresAt > now, authorized,
              identityAccountID == ParcelAccounts.activeID(for: platform),
              identityGeneration == ParcelAccounts.syncGeneration(identityAccountID) else {
            return nil
        }
        return identity.code
    }
    private var remaining: Int {
        guard let identity else { return 0 }
        return max(0, Int(identity.expiresAt.timeIntervalSince(now).rounded(.down)))
    }
    private var remainingText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }
    private var qr: UIImage? {
        guard let code = validCode else { return nil }
        let generator = CIFilter.qrCodeGenerator()
        generator.message = Data(code.utf8)
        generator.correctionLevel = "M"
        guard let ci = generator.outputImage else { return nil }
        let scaled = ci.transformed(by: CGAffineTransform(scaleX: 9, y: 9))
        guard let image = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: image)
    }
    private var barcode: UIImage? {
        guard let code = validCode else { return nil }
        let generator = CIFilter.code128BarcodeGenerator()
        generator.message = Data(code.utf8)
        guard let ci = generator.outputImage else { return nil }
        let scaled = ci.transformed(by: CGAffineTransform(scaleX: 3, y: 3))
        guard let image = CIContext().createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: image)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Label("榛樿璐﹀彿锛? + ParcelAccounts.displayName(
                        ParcelAccounts.activeID(for: platform), platform: platform),
                          systemImage: "person.crop.circle")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    NavigationLink {
                        MultiAccountPage(platformID: platform)
                    } label: {
                        Text("绠＄悊榛樿璐﹀彿").font(.subheadline)
                    }
                }
                if platform == "cainiao" && cainiaoOfficialFallback {
                    VStack(spacing: 12) {
                        if officialPhase == .loading || officialPhase == .ready {
                            ZStack {
                                CainiaoOfficialIdentityWebView(
                                    accountID: identityAccountID
                                ) { phase in
                                    guard identityAccountID == ParcelAccounts.activeID(for: "cainiao"),
                                          identityGeneration == ParcelAccounts.syncGeneration(identityAccountID) else {
                                        officialPhase = .authorizationRequired
                                        return
                                    }
                                    officialPhase = phase
                                }
                                .id(identityAccountID + ":" + String(officialRefresh))
                                .opacity(officialPhase == .ready &&
                                         identityAccountID == ParcelAccounts.activeID(for: "cainiao") &&
                                         identityGeneration == ParcelAccounts.syncGeneration(identityAccountID) ? 1 : 0)
                                .allowsHitTesting(false)
                                .accessibilityHidden(officialPhase != .ready)
                                if officialPhase == .loading {
                                    ProgressView("姝ｅ湪鑾峰彇鑿滈笩韬唤鐮佲€?)
                                }
                            }
                            .frame(height: 265)
                            .background(officialPhase == .ready ? Color.white : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 14))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        } else {
                            Image(systemName: "qrcode")
                                .font(.system(size: 52)).foregroundStyle(.secondary)
                            Text(!authorized ? "璇峰厛鐧诲綍鑿滈笩璐﹀彿" : "鏆傛湭鑾峰彇鑿滈笩鍑哄簱鐮?)
                                .font(.headline)
                            if authorized && cainiaoCertificationUnavailable {
                                Text("褰撳墠缃戦〉鎺ュ彛鏈瘑鍒埌鍑哄簱鐮佽璇侊紝璇锋殏鐢ㄨ彍楦熷畼鏂?App銆?)
                                    .font(.caption).foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            } else if authorized && officialPhase == .authorizationRequired {
                                Text("瀹樻柟缃戦〉闇€瑕佺嫭绔嬮獙璇侊紝鏆傛棤娉曟樉绀恒€?)
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            if !authorized {
                                NavigationLink {
                                    MultiAccountPage(platformID: "cainiao")
                                } label: {
                                    Text("鍓嶅線璐﹀彿鎺堟潈").frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                            } else {
                                Button("閲嶆柊鑾峰彇") { Task { await refresh() } }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(fetching)
                            }
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 24))
                } else if !authorized {
                    VStack(spacing: 15) {
                        Image(systemName: "person.badge.key")
                            .font(.system(size: 44)).foregroundStyle(blue)
                        Text("褰撳墠璐﹀彿鏆傛椂鏃犳硶鑾峰彇韬唤鐮?)
                            .font(.headline)
                        NavigationLink {
                            PlatformAccountsPage()
                        } label: {
                            Text("绠＄悊璐﹀彿鎺堟潈").frame(maxWidth: .infinity)
                        }.buttonStyle(.borderedProminent)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 23))
                } else {
                    VStack(spacing: 14) {
                        if let img = barcode {
                            Button {
                                fullScreen = .barcode
                            } label: {
                                Image(uiImage: img)
                                    .resizable().interpolation(.none)
                                    .scaledToFit().frame(maxWidth: 320, maxHeight: 95)
                                    .padding(12)
                                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                            }.buttonStyle(.plain)
                        }
                        if let img = qr {
                            Button {
                                fullScreen = .qr
                            } label: {
                                Image(uiImage: img)
                                    .resizable().interpolation(.none)
                                    .scaledToFit()
                                    .frame(width: 185, height: 185)
                                    .padding(10)
                                    .background(Color.white, in: RoundedRectangle(cornerRadius: 15))
                            }.buttonStyle(.plain)
                        } else {
                            Image(systemName: "qrcode")
                                .font(.system(size: 110, weight: .ultraLight))
                                .foregroundStyle(.secondary)
                                .frame(width: 210, height: 210)
                        }
                        if fetching {
                            ProgressView(platform == "cainiao" ? "姝ｅ湪璇诲彇鑿滈笩瀹樻柟韬唤鐮佲€? : "姝ｅ湪浠庡钩鍙拌幏鍙栬韩浠界爜鈥?)
                        } else if let _ = validCode {
                            Text("鐐规潯鐮佹垨浜岀淮鐮佸彲鍏ㄥ睆鍑虹ず")
                                .font(.caption).foregroundStyle(.secondary)
                            Text(remainingText + " 鍚庤嚜鍔ㄦ崲鐮?)
                                .font(.caption).foregroundStyle(remaining < 60 ? Color.red : Color.secondary)
                                .monospacedDigit()
                        } else {
                            Text(identity == nil ? "灏氭湭鍙栧緱鏈夋晥韬唤鐮? : "韬唤鐮佸凡杩囨湡锛岃鍒锋柊")
                                .font(.subheadline).foregroundStyle(.orange)
                        }
                        if platform != "cainiao" && identity?.certified != nil {
                            Label(identity?.certified == true ? "宸插疄鍚嶈璇? : "鏈畬鎴愬疄鍚嶈璇?,
                                  systemImage: identity?.certified == true ? "checkmark.shield" : "exclamationmark.shield")
                                .font(.caption)
                                .foregroundStyle(identity?.certified == true ? Color.green : Color.red)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 24))
                    if let mobile = identity?.mobile, platform == "pdd" {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("鍙栦欢浜?).font(.headline)
                            LabeledContent("缁戝畾鎵嬫満鍙?, value: mobile)
                        }
                        .padding(18)
                        .background(Color(uiColor: .secondarySystemGroupedBackground),
                                    in: RoundedRectangle(cornerRadius: 22))
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("韬唤鐮佺紪鍙?).font(.headline)
                        HStack(spacing: 12) {
                            Image("brand_" + platform)
                                .resizable().scaledToFill().frame(width: 34, height: 34)
                                .clipShape(Circle())
                            Text(validCode ?? "鏈幏鍙?)
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                                .minimumScaleFactor(0.6).lineLimit(1)
                                .textSelection(.enabled)
                            Spacer(minLength: 2)
                            Button("澶嶅埗") {
                                if let code = validCode {
                                    UIPasteboard.general.string = code
                                    notice = "韬唤鐮佸凡澶嶅埗銆傝娉ㄦ剰瀹冨彲鑳藉緢蹇繃鏈熴€?
                                }
                            }.disabled(validCode == nil)
                        }
                    }
                    .padding(18)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 22))
                }
                if let failure {
                    Text(failure)
                        .font(.subheadline).foregroundStyle(.orange)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 22)
            .padding(.bottom, 90)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(title + "韬唤鐮?)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await refresh() }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                }.disabled(fetching)
            }
        }
        .task { await refresh() }
        .onAppear { Task { await refresh() } }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await refresh() }
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { date in
            now = date
            if let item = identity, date >= item.expiresAt,
               date >= nextAttempt, !fetching {
                nextAttempt = date.addingTimeInterval(15)
                Task { await refresh() }
            }
        }
        .fullScreenCover(item: $fullScreen) { mode in
            IdentityFullScreenCode(
                mode: mode, code: validCode ?? "",
                expiresAt: identity?.expiresAt ?? Date.distantPast,
                image: mode == .qr ? qr : barcode)
        }
        .alert("韬唤鐮?, isPresented: Binding(get: { notice != nil },
                                             set: { if !$0 { notice = nil } })) {
            Button("纭畾") { notice = nil }
        } message: { Text(notice ?? "") }
    }
    @MainActor private func refresh() async {
        guard !fetching else { return }
        let requestedAccountID = ParcelAccounts.activeID(for: platform)
        if platform == "cainiao" {
            cainiaoOfficialFallback = false
            officialPhase = .loading
            officialRefresh += 1
            cainiaoCertificationUnavailable = false
        }
        fetching = true
        defer { fetching = false }
        let generation = ParcelAccounts.syncGeneration(requestedAccountID)
        if requestedAccountID != identityAccountID || identityGeneration != generation {
            identity = nil
            authorized = false
            cainiaoOfficialFallback = false
        }
        identityGeneration = generation
        if platform == "cainiao" {
            identityAccountID = requestedAccountID
            identity = nil
            ParcelRunLog.record("鑿滈笩韬唤鐮?, "寮€濮嬭幏鍙栭粯璁よ处鍙疯韩浠界爜")
            let session = await ParcelAccounts.hasSession("cainiao", accountID: requestedAccountID)
            ParcelRunLog.record("鑿滈笩韬唤鐮?, "鍖呰９鍚屾鐧诲綍鏍囪锛歕(session ? "鏈夋晥" : "鏈瘑鍒?)")
        }
        authorized = await NativeParcelSync.hasIdentitySession(platform)
        if platform == "cainiao" {
            ParcelRunLog.record("鑿滈笩韬唤鐮?, "鍘熺敓韬唤鐮佷細璇濋妫€鏌ワ細\(authorized ? "閫氳繃" : "鏈€氳繃")")
        }
        guard requestedAccountID == ParcelAccounts.activeID(for: platform),
              generation == ParcelAccounts.syncGeneration(requestedAccountID),
              !Task.isCancelled else {
            identity = nil
            cainiaoOfficialFallback = false
            return
        }
        guard authorized else {
            identity = nil
            failure = nil
            if platform == "cainiao" {
                cainiaoOfficialFallback = true
                officialPhase = .authorizationRequired
                ParcelRunLog.record("鑿滈笩韬唤鐮?, "鏈巿鏉冿紝闇€鍓嶅線璐﹀彿鎺堟潈")
            }
            return
        }
        do {
            let response = try await NativeParcelSync.identityCode(platform)
            guard requestedAccountID == ParcelAccounts.activeID(for: platform),
                  generation == ParcelAccounts.syncGeneration(requestedAccountID),
                  !Task.isCancelled,
                  !response.code.isEmpty, response.expiresAt > Date() else {
                throw NativeSyncError.badResponse("鎺ュ彛鏈繑鍥炴湁鏁堣韩浠界爜")
            }
            identityAccountID = requestedAccountID
            identity = response
            cainiaoOfficialFallback = false
            if platform == "cainiao" {
                ParcelRunLog.record("鑿滈笩韬唤鐮?, "鍘熺敓鎺ュ彛宸茶繑鍥炴湁鏁堣韩浠界爜")
            }
            now = Date()
            failure = nil
            nextAttempt = response.expiresAt
        } catch {
            // An expired/revoked code must never remain scannable.
            identity = nil
            guard requestedAccountID == ParcelAccounts.activeID(for: platform),
                  generation == ParcelAccounts.syncGeneration(requestedAccountID),
                  !Task.isCancelled else {
                cainiaoOfficialFallback = false
                return
            }
            if platform == "cainiao" {
                failure = nil
                cainiaoOfficialFallback = true
                officialPhase = .loading
                // Classify only known failure categories. Never log raw response or credentials.
                let reason = error.localizedDescription.uppercased()
                cainiaoCertificationUnavailable = reason.contains("璁よ瘉鐘舵€佸潎鏈€氳繃")
                let category: String
                if reason.contains("SESSION_EXPIRED") { category = "鎺ュ彛浼氳瘽杩囨湡" }
                else if reason.contains("TOKEN") { category = "缃戝叧浠ょ墝寮傚父" }
                else if reason.contains("ILLEGAL_ACCESS") { category = "鎺ュ彛璁块棶鍙楅檺" }
                else if reason.contains("TRAFFIC_LIMIT") || reason.contains("RGV") { category = "骞冲彴闄愬埗璁块棶" }
                else if reason.contains("鏈夋晥鏈?) { category = "鏈夋晥鏈熷紓甯? }
                else if reason.contains("璁よ瘉鐘舵€佸潎鏈€氳繃") { category = "褰撳墠缃戦〉浼氳瘽涓夐」璁よ瘉鏍囪鍧囦负 false锛屾湭涓嬪彂鍑哄簱鐮? }
                else if reason.contains("浠呰繑鍥炶璇佺姸鎬?) { category = "鎺ュ彛鍙繑鍥炶璇佺姸鎬侊紝鏈笅鍙戝嚭搴撶爜" }
                else if reason.contains("鏈繑鍥炴湁鏁堣韩浠界爜") { category = "鍝嶅簲缂哄皯鏈夋晥韬唤鐮? }
                else if reason.contains("楠岃瘉") { category = "骞冲彴瑕佹眰楠岃瘉鎴栧搷搴斿紓甯? }
                else { category = "鍘熺敓璇锋眰澶辫触" }
                ParcelRunLog.record("鑿滈笩韬唤鐮?, category + "锛屽皾璇曞彧璇诲畼鏂归〉闈?)
            } else {
                failure = error.localizedDescription
            }
        }
    }
}

// The identity screen never performs login, verification or account binding.
enum CainiaoIdentityPhase: String {
    case loading, ready, authorizationRequired, failed
}

private struct CainiaoOfficialIdentityWebView: UIViewRepresentable {
    let accountID: String
    let onPhase: (CainiaoIdentityPhase) -> Void
    private static let entry = URL(string: "https://page.cainiao.com/cn-app-web/identity-code/index.html#/")!

    func makeCoordinator() -> Coordinator { Coordinator(onPhase: onPhase) }
    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = ParcelAccounts.websiteDataStore(for: accountID)
        configuration.defaultWebpagePreferences.preferredContentMode = .mobile
        let web = WKWebView(frame: .zero, configuration: configuration)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.isUserInteractionEnabled = false
        web.load(URLRequest(url: Self.entry, cachePolicy: .reloadIgnoringLocalCacheData))
        ParcelRunLog.record("鑿滈笩韬唤鐮?, "寮€濮嬪畼鏂?H5 鍙妫€鏌?)
        context.coordinator.start(web)
        return web
    }
    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.onPhase = onPhase
    }
    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        coordinator.stop()
        web.stopLoading()
        web.navigationDelegate = nil
        web.uiDelegate = nil
    }

    static let phaseJS = #"""
    (function(){
      if(location.origin!=='https://page.cainiao.com' ||
         location.pathname!=='/cn-app-web/identity-code/index.html')return 'authorizationRequired';
      function visible(node){
        if(!node||!node.getClientRects().length)return false;
        for(var n=node;n;n=n.parentElement){
          var s=getComputedStyle(n);
          if(s.display==='none'||s.visibility==='hidden'||Number(s.opacity)===0)return false;
        }
        return true;
      }
      var frames=document.querySelectorAll('iframe');
      for(var i=0;i<frames.length;i++){
        var f=frames[i];
        if(!visible(f))continue;
        var raw=f.getAttribute('src')||'';
        var r=f.getBoundingClientRect();
        if(r.width<=0||r.height<=0||
           (typeof r.right==='number'&&r.right<=0)||
           (typeof r.bottom==='number'&&r.bottom<=0)||
           (typeof r.left==='number'&&r.left>=innerWidth)||
           (typeof r.top==='number'&&r.top>=innerHeight))continue;
        if(!raw||raw==='about:blank'){
          if(r.width>=innerWidth*0.8&&r.height>=innerHeight*0.5)return 'authorizationRequired';
          continue;
        }
        try{
          var u=new URL(raw,location.href);
          if(/^(login|passport|aq|sec)\./i.test(u.hostname)||
             /(^|\/)(login|punish|verify|baxia)(\.|\/|_|-|$)/i.test(u.pathname))
            return 'authorizationRequired';
        }catch(e){}
      }
      var workflow=document.querySelectorAll('[class*="modal-auth-auth-modal-body-"],[class^="bind-phone-root-"],input,textarea,[contenteditable="true"],[role="textbox"]');
      for(var j=0;j<workflow.length;j++){
        var node=workflow[j],type=(node.type||'').toLowerCase();
        if(/^(hidden|checkbox|radio|button|submit|reset|image|range)$/.test(type))continue;
        if(visible(node))return 'authorizationRequired';
      }
      var code=document.getElementById('auth-code-id');
      if(visible(code)&&code.complete&&code.naturalWidth>0)return 'ready';
      return 'loading';
    })()
    """#

    @MainActor final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var onPhase: (CainiaoIdentityPhase) -> Void
        private var task: Task<Void, Never>?
        private var phase: CainiaoIdentityPhase = .loading
        private var stopped = false
        private var epoch = 0

        init(onPhase: @escaping (CainiaoIdentityPhase) -> Void) {
            self.onPhase = onPhase
        }
        func stop() {
            stopped = true
            task?.cancel()
            task = nil
        }
        private func report(_ next: CainiaoIdentityPhase) {
            guard !stopped, phase != next else { return }
            phase = next
            onPhase(next)
            if next == .ready {
                ParcelRunLog.record("鑿滈笩韬唤鐮?, "瀹樻柟鏉″舰鐮佸凡灏辩华")
            } else if next == .authorizationRequired || next == .failed {
                ParcelRunLog.record("鑿滈笩韬唤鐮?, next == .authorizationRequired ?
                    "瀹樻柟椤甸潰瑕佹眰鐙珛楠岃瘉锛屽凡鍋滄鍙灞曠ず" : "瀹樻柟椤甸潰鏈彇寰楁潯褰㈢爜")
                stop()
            }
        }
        func start(_ web: WKWebView) {
            task?.cancel()
            var waitingSince = Date()
            var authSince: Date?
            task = Task { [weak self, weak web] in
                while !Task.isCancelled {
                    guard let self, let web, !self.stopped else { return }
                    if !web.isLoading, let url = web.url, url.absoluteString != "about:blank" {
                        let epoch = self.epoch
                        if let raw = try? await web.evaluateJavaScript(CainiaoOfficialIdentityWebView.phaseJS),
                           let value = raw as? String, let next = CainiaoIdentityPhase(rawValue: value) {
                            guard !Task.isCancelled, !self.stopped else { return }
                            if epoch != self.epoch { continue }
                            if next == .authorizationRequired {
                                if authSince == nil { authSince = Date() }
                                if self.phase == .ready { self.report(.loading); waitingSince = Date() }
                                if Date().timeIntervalSince(authSince ?? Date()) >= 2 {
                                    self.report(.authorizationRequired)
                                }
                            } else {
                                authSince = nil
                                if next != self.phase && next == .loading { waitingSince = Date() }
                                self.report(next)
                            }
                        }
                    }
                    if self.phase == .ready { waitingSince = Date() }
                    if self.phase == .loading && Date().timeIntervalSince(waitingSince) > 30 {
                        self.report(.failed)
                        return
                    }
                    do { try await Task.sleep(for: .milliseconds(500)) } catch { return }
                }
            }
        }
        private func officialEntry(_ url: URL?) -> Bool {
            guard let url, url.scheme?.lowercased() == "https",
                  url.user == nil, url.password == nil, url.port == nil || url.port == 443 else { return false }
            return url.host?.lowercased() == "page.cainiao.com" &&
                url.path == "/cn-app-web/identity-code/index.html"
        }
        private func allowsFrame(_ url: URL?) -> Bool {
            if url?.absoluteString == "about:blank" { return true }
            guard let url, url.scheme?.lowercased() == "https",
                  url.user == nil, url.password == nil, url.port == nil || url.port == 443,
                  let host = url.host?.lowercased() else { return false }
            return ["cainiao.com", "taobao.com", "tmall.com", "alipay.com", "alibaba.com"].contains {
                host == $0 || host.hasSuffix("." + $0)
            }
        }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let target = action.targetFrame else { decisionHandler(.cancel); return }
            if !target.isMainFrame {
                decisionHandler(allowsFrame(action.request.url) ? .allow : .cancel)
                return
            }
            let allowed = officialEntry(action.request.url)
            decisionHandler(allowed ? .allow : .cancel)
            if !allowed { report(.authorizationRequired) }
        }
        func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            guard response.isForMainFrame else { decisionHandler(.allow); return }
            let allowed = officialEntry(response.response.url)
            let status = (response.response as? HTTPURLResponse)?.statusCode
            ParcelRunLog.record("鑿滈笩韬唤鐮?, "H5 涓婚〉闈?HTTP \(status.map { String($0) } ?? "鏈煡")锛孿(allowed ? "鍏佽" : "宸叉嫤鎴?)")
            decisionHandler(allowed ? .allow : .cancel)
            if !allowed { report(.authorizationRequired) }
        }
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { nil }
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            epoch += 1
            report(.loading)
        }
        private func navigationFailed(_ error: Error) {
            let failure = error as NSError
            if failure.domain == NSURLErrorDomain && failure.code == NSURLErrorCancelled { return }
            ParcelRunLog.record("鑿滈笩韬唤鐮?, "H5 瀵艰埅澶辫触锛岄敊璇紪鍙?\(failure.code)", level: "璀﹀憡")
            report(.failed)
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            navigationFailed(error)
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            navigationFailed(error)
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { report(.failed) }
    }
}

private struct IdentityFullScreenCode: View {
    @Environment(\.dismiss) private var dismiss
    let mode: IdentityPresentation
    let code: String
    let expiresAt: Date
    let image: UIImage?
    @State private var now = Date()
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            VStack(spacing: 30) {
                Spacer()
                if let image, !code.isEmpty, now < expiresAt {
                    Image(uiImage: image)
                        .resizable().interpolation(.none)
                        .scaledToFit()
                        .frame(maxWidth: mode == .qr ? 330 : 500,
                               maxHeight: mode == .qr ? 330 : 260)
                        .rotationEffect(mode == .barcode ? .degrees(90) : .degrees(0))
                        .padding(.vertical, mode == .barcode ? 75 : 0)
                } else {
                    Text("韬唤鐮佸凡澶辨晥锛岃鍏抽棴鍚庡埛鏂?)
                        .foregroundStyle(.red)
                }
                Spacer()
                Text(code)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .lineLimit(2).minimumScaleFactor(0.7)
                    .foregroundStyle(.black)
                    .padding(.horizontal, 22)
                Text(mode == .barcode ? "鏉″舰鐮佸凡鏀惧ぇ锛岃瀵瑰噯鎵爜鍙? :
                                         "浜岀淮鐮佸凡鏀惧ぇ锛岃瀵瑰噯鎵弿鍖?)
                    .font(.caption).foregroundStyle(.gray)
            }
            .padding(.bottom, 35)
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.headline).foregroundStyle(.black)
                            .frame(width: 43, height: 43)
                            .background(Color.black.opacity(0.06), in: Circle())
                    }
                }
                Spacer()
            }.padding(.top, 22).padding(.trailing, 23)
        }
        .preferredColorScheme(.light)
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) {
            now = $0
            if now >= expiresAt { dismiss() }
        }
    }
}

struct ReminderSettingsPage: View {
    @EnvironmentObject private var store: ParcelStore
    @AppStorage("native.reminder.arrival") private var onArrival = true
    @AppStorage("native.reminder.dispatch") private var onDispatch = true
    @AppStorage("native.reminder.transit") private var onTransit = false
    @AppStorage("native.reminder.failure") private var onFailure = true
    @AppStorage("native.reminder.signed") private var onSigned = true
    @AppStorage("native.reminder.exception") private var onException = true
    @AppStorage("native.reminder.collected") private var onCollected = true
    @State private var permission = "鏈鏌?
    var body: some View {
        Form {
            Section("閫氱煡鏉冮檺") {
                LabeledContent("绯荤粺閫氱煡", value: permission)
                Button("璇锋眰閫氱煡鏉冮檺") { Task {
                    _ = await ParcelNotifications.requestPermission()
                    await checkPermission()
                } }
            }
            Section("鍙栦欢鎻愰啋") {
                Toggle("鍚敤閫氱煡鎻愰啋", isOn: Binding(get: { store.snapshot.preferences.reminderEnabled }, set: { v in
                    store.changePreferences { $0.reminderEnabled = v }
                    if v { Task { _ = await ParcelNotifications.requestPermission() } }
                }))
                Toggle("杩愯緭鑺傜偣鏇存柊鎻愰啋", isOn: $onTransit)
                Toggle("姝ｅ湪娲鹃€佹彁閱?, isOn: $onDispatch)
                Toggle("鍖呰９鍒扮珯鎻愰啋", isOn: $onArrival)
                Toggle("绛炬敹鎻愰啋", isOn: $onSigned)
                Toggle("鐗╂祦寮傚父鎻愰啋", isOn: $onException)
                Toggle("宸插彇浠舵彁閱?, isOn: $onCollected)
                Toggle("鍚屾澶辫触鎻愰啋", isOn: $onFailure)
                Stepper("瓒呮椂鎻愰啋锛歕(store.snapshot.preferences.reminderAfterHours) 灏忔椂", value: Binding(
                    get: { store.snapshot.preferences.reminderAfterHours },
                    set: { value in store.changePreferences { $0.reminderAfterHours = value } }), in: 1...168)
            }
            Section {
                Text("浠呭湪鎴愬姛鍚屾鍒版柊鐘舵€佹椂鎻愰啋锛涘悗鍙伴€氱煡鏃舵満鐢?iOS 鍐冲畾銆?)
                    .font(.footnote).foregroundStyle(.secondary)
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }.navigationTitle("鍙栦欢鎻愰啋")
         .task { await checkPermission() }
    }
    private func checkPermission() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        permission = switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: "宸插厑璁?
        case .denied: "宸叉嫆缁?
        default: "鏈厑璁?
        }
    }
}

struct AppearanceSettingsPage: View {
    @EnvironmentObject private var store: ParcelStore
    @AppStorage("native.appearance.color") private var themeColor = "blue"
    var body: some View {
        Form {
            Section("澶栬") {
                Picker("澶栬妯″紡", selection: Binding(
                    get: { store.snapshot.preferences.appearanceMode },
                    set: { v in store.changePreferences { $0.appearanceMode = v } })) {
                    Text("璺熼殢绯荤粺").tag("system")
                    Text("娴呰壊妯″紡").tag("light")
                    Text("娣辫壊妯″紡").tag("dark")
                }
                Picker("涓婚棰滆壊", selection: $themeColor) {
                    Text("澶╃┖钃濓紙榛樿锛?).tag("blue")
                    Text("鏄熻緣绱?).tag("purple")
                    Text("闈掓煚缁?).tag("green")
                    Text("鍝佺墝姗?).tag("orange")
                }

            }
            Section { Text("涓婚鑹蹭細褰卞搷 App 瀵艰埅銆佹寜閽拰寮鸿皟鑹诧紝榛樿澶╃┖钃濄€?)
                .font(.footnote).foregroundStyle(.secondary) }
        }.navigationTitle("澶栬涓庢樉绀?)
    }
}

struct LiveSettingsPage: View {
    @EnvironmentObject private var store: ParcelStore
    @AppStorage("native.live.style") private var liveStyle = "glass"
    @AppStorage("native.live.expiry") private var expiry = "10鍒嗛挓"
    @State private var previewMode = "expanded"

    private var previewPending: [Parcel] {
        store.snapshot.parcels.filter { $0.type == "delivery" && $0.isPending }
            .sorted { ($0.arrivedAt ?? $0.createdAt) > ($1.arrivedAt ?? $1.createdAt) }
    }
    private var previewTint: Color {
        switch liveStyle {
        case "white": return Color(red: 0.18, green: 0.43, blue: 0.81)
        case "black": return Color(red: 1, green: 0.72, blue: 0.35)
        default: return Color(red: 0.46, green: 0.82, blue: 1)
        }
    }

    var body: some View {
        Form {
            Section("棰勮") {
                VStack(spacing: 14) {
                    Picker("棰勮妯″紡", selection: $previewMode) {
                        Text("灞曞紑").tag("expanded")
                        Text("鏈睍寮€").tag("compact")
                        Text("閿佸睆").tag("lock")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    livePreview
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .listRowSeparator(.hidden)
            }
            Section("瀹炴椂娲诲姩") {
                Toggle("寮€鍚疄鏃舵椿鍔?, isOn: Binding(
                    get: { store.snapshot.preferences.liveActivityEnabled },
                    set: { enabled in
                        LiveActivityCoordinator.resetSession()
                        store.changePreferences { $0.liveActivityEnabled = enabled }
                    }
                ))
                Picker("鐏靛姩宀涙牱寮?, selection: $liveStyle) {
                    Text("娴佸厜鐜荤拑").tag("glass")
                    Text("娓呯埥鐧?).tag("white")
                    Text("鏋佸榛?).tag("black")
                }
                .onChange(of: liveStyle) { _, _ in
                    Task { await LiveActivityCoordinator.updateAppearance() }
                }
                Picker("鏄剧ず鏃堕暱", selection: $expiry) {
                    Text("5鍒嗛挓").tag("5鍒嗛挓")
                    Text("10鍒嗛挓").tag("10鍒嗛挓")
                    Text("30鍒嗛挓").tag("30鍒嗛挓")
                    Text("2灏忔椂").tag("2灏忔椂")
                }
                .onChange(of: expiry) { _, _ in
                    LiveActivityCoordinator.resetSession()
                    Task { await LiveActivityCoordinator.updateAppearance() }
                }
            }
        }
        .navigationTitle("瀹炴椂娲诲姩锛堢伒鍔ㄥ矝锛?)
        .onAppear {
            if !["5鍒嗛挓", "10鍒嗛挓", "30鍒嗛挓", "2灏忔椂"].contains(expiry) {
                expiry = "10鍒嗛挓"
                LiveActivityCoordinator.resetSession()
            }
            if store.snapshot.preferences.liveActivityEnabled {
                Task { await LiveActivityCoordinator.update(with: store.snapshot.parcels) }
            }
        }
    }
    private var livePreview: some View {
        let state = LiveActivityCoordinator.presentationState(parcels: store.snapshot.parcels, stations: store.snapshot.stations, style: liveStyle)
        return Group {
            if previewMode == "compact" {
                HStack(spacing: 34) {
                    Image(systemName: "shippingbox.fill")
                        .font(.system(size: 16, weight: .semibold))
                    Text(previewPending.count > 99 ? "99+" : "\(previewPending.count)")
                        .font(.system(size: 17, weight: .medium, design: .rounded))
                        .monospacedDigit()
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 17)
                .frame(height: 37)
                .background(Color.black, in: Capsule())
            } else if previewMode == "lock" {
                PickupLockScreenView(state: state)
                    .background(PickupPalette.lockBackground(liveStyle), in: RoundedRectangle(cornerRadius: 25))
            } else {
                VStack(spacing: 6) {
                    HStack {
                        Label("寰呭彇鍖呰９", systemImage: "shippingbox.fill")
                            .foregroundStyle(PickupPalette.accent(liveStyle))
                        Spacer()
                        Text("\(state.pending) 浠?).monospacedDigit()
                    }.font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                    PickupExpandedView(state: state)
                }
                .padding(12)
                .background(Color.black, in: RoundedRectangle(cornerRadius: 25))
            }
        }
    }
}

// Actual package data preview; WidgetKit renders the same snapshot as the
// main App, never a fabricated or internet-fetched sample.
// Preview uses the same ParcelHelper blue-card vocabulary as the actual
// WidgetKit extension. Unlike a mockup, rows are populated from ParcelStore.
struct HomeWidgetSettingsPage: View {
    @EnvironmentObject private var store: ParcelStore
    @State private var selectedSize = "medium"
    @State private var writeStatus: String?

    private var showTransit: Binding<Bool> {
        Binding(get: { store.snapshot.preferences.widgetShowTransit },
                set: { value in store.changePreferences { $0.widgetShowTransit = value } })
    }

    private var pending: [Parcel] {
        store.snapshot.parcels.filter { $0.type == "delivery" && $0.isPending }
            .sorted { ($0.trackUpdatedAt ?? $0.createdAt) > ($1.trackUpdatedAt ?? $1.createdAt) }
    }
    private var transit: [Parcel] {
        store.snapshot.parcels.filter { $0.type == "delivery" && $0.isTransit }
            .sorted { ($0.trackUpdatedAt ?? $0.createdAt) > ($1.trackUpdatedAt ?? $1.createdAt) }
    }
    private var slots: Int {
        selectedSize == "small" ? 2 : (selectedSize == "medium" ? 3 : 7)
    }
    private var visible: [Parcel] {
        let first = Array(pending.prefix(slots))
        guard showTransit.wrappedValue else { return first }
        return first + Array(transit.prefix(max(0, slots - first.count)))
    }
    private var blueGradient: LinearGradient {
        LinearGradient(colors: [Color(red: 0.23, green: 0.48, blue: 0.95),
                                Color(red: 0.12, green: 0.29, blue: 0.58)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        Form {
            Section("棰勮") {
                // Keep picker, preview, and explanation in a single Form row.
                // Form's automatic inset separators were leaving a short line
                // on the right; explicit dividers span the complete row.
                VStack(spacing: 12) {
                    Picker("灏哄", selection: $selectedSize) {
                        Text("灏忓彿").tag("small")
                        Text("涓彿").tag("medium")
                        Text("澶у彿").tag("large")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    Divider()
                        .frame(maxWidth: .infinity)

                    HStack {
                        Spacer(minLength: 0)
                        widgetPreview
                            .frame(width: selectedSize == "small" ? 158 : 310,
                                   height: selectedSize == "large" ? 337 : 161)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)

                    Divider()
                        .frame(maxWidth: .infinity)
                    Text("棰勮浣跨敤褰撳墠鏈湴鍖呰９銆?)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)
            }
            Section("鏄剧ず") {
                Toggle("鍖呭惈鍦ㄩ€斿寘瑁?, isOn: showTransit)

            }
            Section("鍏变韩鏁版嵁涓庣鍚?) {
                LabeledContent("App Groups",
                               value: HomeWidgetSharedStore.activeGroup != nil
                                    ? "褰撳墠绛惧悕鍙闂? : "褰撳墠绛惧悕鏈厤缃?)
                LabeledContent("鏋勫缓鍏变韩缁?) {
                    Text(HomeWidgetSharedStore.configuredGroup.isEmpty
                         ? "鏈啓鍏? : HomeWidgetSharedStore.configuredGroup)
                        .font(.caption)
                        .textSelection(.enabled)
                        .multilineTextAlignment(.trailing)
                }
                Text("涓?App 涓?Widget 蹇呴』閫氳繃绛惧悕鑾峰緱鍚屼竴涓?App Group锛屼笖涓庢瀯寤哄叡浜粍涓€鑷淬€傛湰椤典粎楠岃瘉涓?App 鐨勮闂潈闄愩€傝嫢涓嶅尮閰嶏紝璇蜂娇鐢ㄨ嚜瀹氫箟鍏变韩缁勬墜鍔ㄦ瀯寤恒€?)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Link(destination: URL(string: "https://github.com/O96u/ParcelHelper/actions/workflows/build-ipa.yml")!) {
                    Label("鍓嶅線 GitHub 鑷畾涔夊皬缁勪欢鏋勫缓", systemImage: "arrow.up.right.square")
                        .font(.subheadline)
                }
                if !HomeWidgetSharedStore.isAvailable {
                    Label("褰撳墠绛惧悕鏃犳硶璁块棶鏋勫缓 App Group锛岃妫€鏌ヤ富 App 涓?Widget 绛惧悕銆?,
                          systemImage: "exclamationmark.shield")
                        .font(.footnote).foregroundStyle(.orange)
                } else if HomeWidgetSharedStore.canReadSnapshot {
                    Label("宸茶鍙栧叡浜揩鐓?, systemImage: "checkmark.circle.fill")
                        .font(.footnote).foregroundStyle(.green)
                } else {
                    Label("鍏变韩缁勫彲璁块棶锛屼絾娌℃湁鍙鍙栫殑鍖呰９蹇収銆?, systemImage: "exclamationmark.circle")
                        .font(.footnote).foregroundStyle(.orange)
                }
                Button("閲嶆柊鍐欏叆灏忕粍浠舵暟鎹?) {
                    store.persist(forceWidgetReload: true)
                    writeStatus = "宸茶姹傚啓鍏ュ叡浜揩鐓э紱姝ｅ湪妫€鏌モ€?
                    Task { @MainActor in
                        await store.flushPersistence()
                        writeStatus = HomeWidgetSharedStore.canReadSnapshot
                            ? "涓?App 宸茶鍒板叡浜揩鐓э紝璇峰洖鍒版闈㈤獙璇?Widget 鏄惁鑳借鍙?
                            : (HomeWidgetSharedStore.isAvailable
                               ? "鏈鍒板叡浜揩鐓э紝璇锋鏌ュ瓨鍌ㄥ啓鍏ユ儏鍐?
                               : "褰撳墠绛惧悕鏃犳硶璁块棶鏋勫缓鍏变韩缁勶紝璇锋鏌ョ鍚?)
                    }
                }
                if let writeStatus {
                    Text(writeStatus).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section("瀹夎鎻愮ず") {
                Text("妗岄潰闀挎寜绌虹櫧澶?鈫?缂栬緫 鈫?娣诲姞灏忕粍浠?鈫?鍖呰９鍔╂墜銆?)
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("灏忕粍浠?)
    }

    private var widgetPreview: some View {
        ParcelHomeContent(model: store.homeWidgetSnapshot(), sharedGroupReady: true, snapshotReady: true,
                          family: selectedSize == "small" ? .systemSmall : selectedSize == "large" ? .systemLarge : .systemMedium) { _, compact in
            Image(systemName: "circle")
                .font(.system(size: compact ? 16 : 19))
                .foregroundStyle(.secondary)
                .frame(width: compact ? 21 : 29, height: 29)
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 19))
    }
}

struct RefreshSettingsPage: View {
    @AppStorage("native.refresh.app") private var appMin = 15
    @AppStorage("native.bg.refresh.enabled") private var backgroundEnabled = true
    @AppStorage("native.bg.refresh.registration") private var registration = "灏氭湭妫€鏌?
    @AppStorage("native.bg.refresh.scheduleStatus") private var scheduleStatus = "灏氭湭鐢宠"
    @AppStorage("native.bg.refresh.nextScheduledAt") private var nextScheduled = 0.0
    @AppStorage("native.bg.refresh.lastStarted") private var lastStarted = 0.0
    @AppStorage("native.bg.refresh.lastFinished") private var lastFinished = 0.0
    @AppStorage("native.bg.refresh.lastResult") private var lastResult = "灏氭湭杩愯"

    private func dateLabel(_ value: Double) -> String {
        value > 0 ? Date(timeIntervalSince1970: value).formatted(date: .abbreviated, time: .shortened) : "鏃?
    }

    var body: some View {
        Form {
            Section("鍓嶅彴鑷姩鍚屾") {
                Stepper("鍒锋柊闂撮殧锛歕(appMin) 鍒嗛挓", value: $appMin, in: 5...120, step: 5)
                Text("杈惧埌闂撮殧鏃跺皾璇曞悓姝ワ紱鎵嬪姩鍒锋柊涓嶅彈姝ら棿闅旈檺鍒躲€?)
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("鍚庡彴鏅鸿兘鍒锋柊") {
                Toggle("鍏佽鍚庡彴鍒锋柊", isOn: $backgroundEnabled)
                Text("鍚庡彴鐢?iOS 璋冨害锛氬皬绫炽€佷赴宸㈠強宸插惎鐢ㄧ殑杩愬崟鏌ヨ鏈嶅姟鍙皾璇曡繍琛岋紝鍗充娇褰撳墠娌℃湁鍖呰９涔熷彲鍙戠幇鏂颁欢銆傝彍楦熶笌鎷煎澶氫緷璧?WebKit 浼氳瘽锛屾殏淇濈暀鍓嶅彴鏌ヨ銆備綆鐢甸噺銆佺郴缁熼檺鍒跺拰寮哄埗鍏抽棴 App 鍧囧彲鑳芥殏鍋滃悗鍙板埛鏂般€?)
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("鍚庡彴璇婃柇") {
                LabeledContent("浠诲姟娉ㄥ唽", value: registration)
                LabeledContent("浠诲姟鏍囪瘑", value: ParcelBackgroundRefresh.identifier).font(.caption)
                LabeledContent("绯荤粺鍚庡彴鍒锋柊", value: UIApplication.shared.backgroundRefreshStatus == .available ? "鍙敤" : "涓嶅彲鐢?)
                LabeledContent("浣庣數閲忔ā寮?, value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "寮€鍚? : "鍏抽棴")
                LabeledContent("鐢宠鐘舵€?, value: scheduleStatus)
                LabeledContent("鏈€鏃╃敵璇锋椂闂?, value: dateLabel(nextScheduled))
                LabeledContent("鏈€杩戝紑濮?, value: dateLabel(lastStarted))
                LabeledContent("鏈€杩戠粨鏉?, value: dateLabel(lastFinished))
                LabeledContent("鏈€杩戠粨鏋?, value: lastResult)
                Button("閲嶆柊鐢宠鍚庡彴鍒锋柊") { ParcelBackgroundRefresh.scheduleNext() }
                    .disabled(!backgroundEnabled)
                Text("鏈€鏃╃敵璇锋椂闂翠笉鏄郴缁熸壙璇虹殑鎵ц鏃堕棿銆?).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("鍒锋柊棰戠巼")
        .onChange(of: backgroundEnabled) { _, enabled in
            if enabled { ParcelBackgroundRefresh.scheduleNext() }
            else { ParcelBackgroundRefresh.cancelScheduled() }
        }
        .onChange(of: appMin) { _, _ in
            ParcelBackgroundRefresh.scheduleNext()
            ParcelStore.shared.persist()
        }
    }
}

struct FAQSettingsPage: View {
    private let answers: [(String,String)] = [
        ("鎬庢牱娣诲姞鍖呰９锛?, "鍦ㄥ寘瑁归〉鐐瑰嚮鍙充笂瑙掑姞鍙锋煡璇㈣繍鍗曪紝鎴栭€氳繃銆屽鍏ュ寘瑁广€嶈鍙栧凡鎺堟潈骞冲彴鐨勮鍗曘€備篃鍙互澶嶅埗鍙栦欢鐭俊鍐嶆墦寮€鍖呰９鍔╂墜杩涜璇嗗埆锛岀‘璁ゅ悗淇濆瓨銆?),
        ("鍖呰９鎼滅储鍦ㄥ摢閲岋紵", "鍖呰９椤甸潰鍙充笂瑙掔殑鏀惧ぇ闀滅敤浜庡睍寮€鎼滅储妗嗭紱鍐嶆鐐瑰嚮鍙互鏀惰捣銆傚彲鎼滅储鍙栦欢鐮併€佽繍鍗曞彿銆佸晢鍝併€佸揩閫掑叕鍙稿拰椹跨珯銆?),
        ("鐗╂祦鏄剧ず宸茬鏀讹紝涓轰粈涔堣繕涓嶆槸宸插彇浠讹紵", "鐗╂祦銆屽凡绛炬敹銆嶅彲鑳界敱椹跨珯鎴栦唬鏀剁偣浠ｇ锛屼笉涓€瀹氭槸鏈汉宸插彇銆傚彧鏈夋槑纭殑鍙栦欢瀹屾垚璁板綍鎴栨墜鍔ㄦ爣璁帮紝鎵嶆樉绀轰负銆屽凡鍙栦欢銆嶃€?),
        ("鎬庢牱鎵嬪姩鏍囪宸插彇浠讹紵", "杩涘叆鍖呰９璇︽儏鐐瑰嚮銆屾爣璁板凡鍙栥€嶏紝鎴栧湪鍖呰９鍒楄〃涓乏婊戞搷浣溿€傚凡鍙栬褰曚細璁″叆鍙栦欢缁熻銆?),
        ("鍒锋柊棰戠巼鎬庢牱鐢熸晥锛?, "璁剧疆鐨勫垎閽熸暟鎺у埗鍓嶅彴鑷姩妫€鏌ワ紝涔熶綔涓哄悗鍙板拰 Widget 鏅鸿兘璋冨害鐨勫亸濂藉€笺€傚悗鍙版湁鐪佺數涓嬮檺锛屼笖 iOS 涓嶄繚璇佹寜鏃跺敜閱掞紱涓诲姩涓嬫媺鍒锋柊鍙彟琛岃Е鍙戞煡璇€?),
        ("涓轰粈涔堟湁浜涜鍗曟垨鐗╂祦杞ㄨ抗娌℃湁鍚屾锛?, "宸叉巿鏉冧笉浠ｈ〃涓€瀹氳鍙栨垚鍔熴€傛窐瀹濄€佷含涓滈€氳繃鐙珛缃戦〉鐧诲綍浼氳瘽璇诲彇璁㈠崟鍜岀墿娴侊紝缃戦〉鏈姞杞藉畬鎴愩€佸畨鍏ㄩ獙璇併€侀〉闈㈢粨鏋勫彉鍖栥€佽繍鍗曞彿鏆傛湭鐢熸垚鎴栨瘡杞暟閲忛檺鍒堕兘鍙兘瀵艰嚧婕忚銆傝鍦ㄣ€岃缃?鈫?杩愯鏃ュ織銆嶆煡鐪嬪疄闄呰鍙栧埌鐨勮鍗曟暟銆佹湁鏁堣繍鍗曟暟涓庤烦杩囧師鍥犮€?),
        ("浜笢鏈夌墿娴佷俊鎭紝鍗存樉绀?0 浠舵垨鏃犳硶閲嶆柊鍚屾锛?, "鍏堝湪銆岃处鍙锋巿鏉?鈫?浜笢璐﹀彿銆嶇‘璁ょ綉椤电櫥褰曟湁鏁堬紝鍐嶅悓姝ュ苟鏌ョ湅銆岃繍琛屾棩蹇椼€嶃€備含涓滀紭鍏堣鍙栧畼鏂硅鍗?JSON 鍜岀湡瀹炵墿娴佽繘搴﹂摼鎺ワ紱鑻ユ殏鏈敓鎴愯繍鍗曞彿锛屼絾瀹樻柟璁㈠崟宸叉湁鏄庣‘鐨勪紶缁熷揩閫掕繘搴︽垨鍙栦欢鐮侊紝涔熷彲瀵煎叆璁㈠崟鍏宠仈鐨勭墿娴佽褰曘€傜閫併€佽櫄鎷熷晢鍝併€佸彇娑堣鍗曚笉浼氫吉瑁呮垚蹇€掋€傚崟绗斿紓甯稿彲璺宠繃锛屾暣杞儴鍒嗘垚鍔熶細淇濈暀缁撴灉锛涘钩鍙板畨鍏ㄩ獙璇佷粛闇€鏈汉瀹屾垚銆?),
        ("娓呯┖鏃ュ織鎴?API 閰嶇疆闇€瑕佺‘璁ゅ悧锛?, "闇€瑕併€傛竻绌鸿繍琛屾棩蹇椼€佹竻鐞嗙紦瀛?鏌ヨ鍘嗗彶銆佸垹闄ゅ巻鍙插寘瑁广€佽В闄よ处鍙锋巿鏉冧互鍙婃竻闄ゅ揩閫掗笩鎴栧揩閫?00 鐨?API 閰嶇疆锛屽潎椤诲湪璀﹀憡寮圭獥涓槑纭‘璁わ紱鐩存帴杩斿洖鎴栫偣鍑诲彇娑堜笉浼氭墽琛屽垹闄ゃ€?),
        ("濡備綍鏌ョ湅鎴栧垎浜繍琛屾棩蹇楋紵", "鎵撳紑銆岃缃?鈫?杩愯鏃ュ織銆嶏紝鍙互鎸夋潵婧愮瓫閫夛紝鐐瑰嚮銆屽埛鏂般€嶆煡鐪嬫渶鏂拌褰曪紝鎴栥€屽鍒跺叏閮ㄣ€嶅垎浜瘖鏂俊鎭€傛渶杩?240 鏉¤褰曚粎淇濆瓨鍦ㄦ湰鏈猴紝鏄剧ず涓枃骞冲彴鍚嶇О锛屼笉浼氫笂浼犵櫥褰曞嚟鎹垨璁㈠崟璇︽儏锛涘垎浜墠浠嶅缓璁鏌ュ唴瀹广€傛竻绌烘搷浣滈渶瑕佷簩娆＄‘璁ゃ€?),
        ("蹇€掗笩鍜屽揩閫?00鎬庢牱閰嶇疆锛?, "涓よ€呮槸鐙珛鐨勫鐢ㄧ墿娴佹煡璇㈡湇鍔°€傚厛灏濊瘯鍖呰９鏉ユ簮骞冲彴鐨勬暟鎹紝鍐嶄娇鐢ㄥ凡閰嶇疆鐨勫揩閫掗笩銆佸揩閫?00 API锛涘厤璐规煡璇㈡槸鍗曠嫭寮€鍏炽€傚揩閫?00闇€鑷鐢宠 Customer 鍜?Key锛屽苟閬靛畧鏈嶅姟娆℃暟涓庤垂鐢ㄩ檺鍒躲€?),
        ("鍖呰９鍔╂墜鑳藉湪鍚庡彴瀹炴椂鎺ㄩ€佺墿娴佸悧锛?, "鏈夋椿璺冨寘瑁规椂锛孉pp 浼氳姹傜郴缁熷畨鎺掍綆棰戣交閲?API 鍒锋柊锛岀洰鍓嶄粎瑕嗙洊灏忕背涓庝赴宸€傜郴缁熶笉淇濊瘉鎵ц鏃跺埢锛岀綉椤靛钩鍙颁粛椤诲墠鍙板悓姝ワ紝涔熸病鏈変簯绔?APNs 瀹炴椂鎺ㄩ€併€傝幏鍙栧埌鏂扮墿娴佺姸鎬佸悗鎵嶄細瀹夋帓鏈湴閫氱煡銆?),
        ("涓轰粈涔堟壘涓嶅埌涓诲睆骞曞皬缁勪欢锛?, "鏂扮増鎻愪緵灏忋€佷腑銆佸ぇ鍙?WidgetKit 灏忕粍浠躲€傚鏋滃畨瑁呭悗鏈嚭鐜帮紝闇€妫€鏌ヤ富 App 涓庡皬缁勪欢鎵╁睍鏄惁鍒嗗埆姝ｇ‘绛惧悕锛屼笖鎷ユ湁鍏卞悓鐨?App Group锛涜瘉涔﹀垪鍑?App Groups 涓嶄唬琛ㄦ墿灞曚竴瀹氱鍚嶆垚鍔熴€?),
        ("鐏靛姩宀涗负浠€涔堜笉鏄剧ず锛?, "闇€瑕佹敮鎸佸疄鏃舵椿鍔ㄧ殑 iPhone 鍜?iOS 绯荤粺锛屽苟鍦ㄧ郴缁熶腑鍏佽璇ュ姛鑳姐€備娇鐢ㄧ涓夋柟璇佷功閲嶆柊绛惧悕鏃讹紝鑻ョ己灏戠浉鍏虫巿鏉冿紝涔熷彲鑳芥棤娉曞惎鍔ㄥ疄鏃舵椿鍔ㄣ€?),
        ("鍓创鏉胯兘璇嗗埆蹇€掕繍鍗曞彿鍚楋紵", "鍙互銆傚鍒?SF銆乑T銆丣T銆丣D 绛夊瓧姣嶅墠缂€鐨勮繍鍗曞彿锛屾垨鑰呭寘鍚€岃繍鍗曞彿銆嶃€屽揩閫掑崟鍙枫€嶇殑鏂囧瓧锛屾墦寮€ App 鍚庝細寮圭獥纭鏄惁瀵煎叆銆傚崟鐙殑绾暟瀛椾笉鑷姩璇嗗埆锛屼互鍏嶆妸鎵嬫満鍙枫€侀獙璇佺爜鍜岃鍗曠紪鍙疯褰撴垚杩愬崟銆傚彇浠剁煭淇″師鏈夎瘑鍒柟寮忎繚鎸佷笉鍙樸€?),
        ("蹇嵎鎸囦护鍙互瀵煎叆蹇€掔煭淇″悧锛?, "鏀寔銆屽鍏ュ揩閫掓枃瀛椼€嶅拰銆岃瘑鍒壀璐存澘銆嶄袱涓?App 蹇嵎鎸囦护鍔ㄤ綔銆備篃鍙互鐩存帴澶嶅埗鐭俊鎴栧甫蹇€掑墠缂€鐨勮繍鍗曞彿锛岀劧鍚庢墦寮€鍖呰９鍔╂墜纭瀵煎叆銆傛槸鍚﹁兘鍦ㄥ揩鎹锋寚浠や腑鐪嬪埌杩欎簺鍔ㄤ綔锛屼粛鍙栧喅浜庨噸绛惧悕鍚庣殑 iOS 绯荤粺娉ㄥ唽鎯呭喌銆?),
        ("鑳借嚜鍔ㄨ鍙栨墜鏈烘敹鍒扮殑鐭俊鍚楋紵", "iOS 涓嶅厑璁告櫘閫?App 鐩存帴璇诲彇鐭俊鏁版嵁搴撱€傚彲浠ュ鍒剁煭淇″悗鎵撳紑 App锛屾垨鍦ㄧ郴缁熷揩鎹锋寚浠よ嚜鍔ㄥ寲涓嚜琛岃缃煭淇¤Е鍙戝櫒銆?),
        ("鏁版嵁淇濆瓨鍦ㄥ摢閲岋紵", "鍖呰９鏁版嵁榛樿淇濆瓨鍦ㄦ湰鏈?App 鐨?Documents 鐩綍銆傚嵏杞?App 鍙兘鍒犻櫎鏈満鍖呰９鏁版嵁锛岄噸瑁呭墠璇锋敞鎰忓浠姐€?)
    ]
    var body: some View {
        List { ForEach(answers, id: \.0) { item in
            VStack(alignment: .leading, spacing: 8) {
                Text(item.0).font(.headline)
                Text(item.1).font(.subheadline).foregroundStyle(.secondary)
            }.padding(.vertical, 7)
        } }
        .navigationTitle("甯歌闂")
    }
}

struct CacheSettingsPage: View {
    @EnvironmentObject private var store: ParcelStore
    @State private var confirmOldParcels = false
    @State private var confirmingHistory = false
    @State private var confirmingCache = false
    @State private var clearing = false
    @State private var cacheBytes: Int64 = 0
    @State private var notice: String?

    private var expired: [Parcel] {
        let deadline = Date().addingTimeInterval(-30 * 24 * 3600)
            .timeIntervalSince1970 * 1000
        return store.snapshot.parcels.filter {
            $0.isDone && ($0.pickedAt ?? $0.createdAt) < deadline
        }
    }
    private var cacheDirectory: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
    }
    private var cacheSizeText: String {
        ByteCountFormatter.string(fromByteCount: cacheBytes, countStyle: .file)
    }

    var body: some View {
        Form {
            Section {
                LabeledContent("App 鏈湴缂撳瓨", value: cacheSizeText)
                Text("鍖呭惈缃戠粶鍝嶅簲鍜?App 缂撳瓨鐩綍銆傜綉椤电紦瀛樹篃浼氭竻鐞嗭紝浣?WebKit 涓嶆彁渚涚簿纭瓧鑺傜粺璁°€?)
                    .font(.footnote).foregroundStyle(.secondary)
                Button {
                    confirmingCache = true
                } label: {
                    HStack {
                        Label("娓呴櫎瀹為檯缂撳瓨", systemImage: "trash")
                        Spacer()
                        if clearing { ProgressView().controlSize(.small) }
                    }
                }
                .disabled(clearing)
            } header: {
                Text("缂撳瓨")
            } footer: {
                Text("涓嶄細娓呴櫎鐧诲綍 Cookie銆佽处鍙锋巿鏉冦€並eychain銆佺墿娴佽褰曟垨椹跨珯淇℃伅銆?)
            }

            Section("鎼滅储鍘嗗彶") {
                LabeledContent("鏈€杩戞煡蹇€掕褰?, value: "\(NativeTracking.history().count) 鏉?)
                Button("娓呯┖鏌ヨ鍘嗗彶", role: .destructive) {
                    confirmingHistory = true
                }
                .disabled(NativeTracking.history().isEmpty)
            }

            Section("鍘嗗彶鍖呰９锛堥潪缂撳瓨锛?) {
                LabeledContent("宸插彇瓒呰繃 30 澶?, value: "\(expired.count) 浠?)
                Button("娓呯悊鍘嗗彶宸插彇鍖呰９", role: .destructive) {
                    confirmOldParcels = true
                }
                .disabled(expired.isEmpty)
                Text("涓庣紦瀛樺垎寮€澶勭悊銆備笉浼氬垹闄ゅ湪閫斻€佸緟鍙栧寘瑁广€?)
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("娓呴櫎缂撳瓨")
        .task { updateCacheSize() }
        .alert("纭娓呴櫎缂撳瓨锛?, isPresented: $confirmingCache) {
            Button("鍙栨秷", role: .cancel) {}
            Button("娓呴櫎缂撳瓨", role: .destructive) {
                Task { await clearCaches() }
            }
        } message: {
            Text("灏嗗垹闄ゆ湰鏈虹殑缂撳瓨鏂囦欢骞舵竻鐞嗗彲娓呴櫎鐨勭綉椤电紦瀛橈紱涓嶄細鍒犻櫎鍖呰９銆佽处鍙锋巿鏉冩垨鐧诲綍鍑嵁銆?)
        }
        .alert("纭娓呴櫎鏌ヨ鍘嗗彶锛?, isPresented: $confirmingHistory) {
            Button("娓呯┖", role: .destructive) {
                NativeTracking.clearHistory()
                notice = "鏌ヨ鍘嗗彶宸叉竻绌恒€?
            }
            Button("鍙栨秷", role: .cancel) {}
        } message: {
            Text("浠呮竻闄ゆ煡蹇€掔殑鏈€杩戞悳绱㈣褰曘€?)
        }
        .alert("纭鍒犻櫎鍘嗗彶鍖呰９锛?, isPresented: $confirmOldParcels) {
            Button("鍒犻櫎 \(expired.count) 浠?, role: .destructive) {
                let ids = expired.map(\.uuid)
                for id in ids { store.delete(id) }
                notice = "宸插垹闄?\(ids.count) 鏉″巻鍙插寘瑁硅褰曘€?
            }
            Button("鍙栨秷", role: .cancel) {}
        } message: {
            Text("鍒犻櫎鍚庢棤娉曟挙閿€锛屽悗缁悓姝ヤ笉浼氳嚜鍔ㄦ仮澶嶈繖浜涘凡鍒犻櫎鐨勮褰曘€?)
        }
        .alert("娓呯悊缁撴灉", isPresented: Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } }
        )) {
            Button("鐭ラ亾浜?, role: .cancel) { notice = nil }
        } message: {
            Text(notice ?? "")
        }
    }

    private func directoryBytes(at url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let attrs = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  attrs.isRegularFile == true else { continue }
            total += Int64(attrs.fileSize ?? 0)
        }
        return total
    }

    private func updateCacheSize() {
        cacheBytes = cacheDirectory.map(directoryBytes(at:)) ?? 0
    }

    private func clearCaches() async {
        guard !clearing else { return }
        clearing = true
        defer { clearing = false }

        let before = cacheBytes
        URLCache.shared.removeAllCachedResponses()
        // Only caches: preserve WebKit cookies, LocalStorage and login tokens.
        let webStore = WKWebsiteDataStore.default()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            webStore.removeData(
                ofTypes: [WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache],
                modifiedSince: .distantPast
            ) {
                continuation.resume()
            }
        }

        var failures = 0
        if let dir = cacheDirectory,
           let files = try? FileManager.default.contentsOfDirectory(
               at: dir, includingPropertiesForKeys: nil
           ) {
            for file in files {
                do { try FileManager.default.removeItem(at: file) }
                catch { failures += 1 }
            }
        }
        updateCacheSize()
        let released = max(0, before - cacheBytes)
        notice = "缂撳瓨娓呯悊瀹屾垚锛岄噴鏀剧害 \(ByteCountFormatter.string(fromByteCount: released, countStyle: .file))銆? +
            (failures > 0 ? "鏈?\(failures) 椤硅绯荤粺鍗犵敤锛屾湭鑳藉垹闄ゃ€? : "") +
            " 鐧诲綍鐘舵€佸拰鍖呰９淇℃伅宸蹭繚鐣欍€?
    }
}
