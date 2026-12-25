import SwiftUI
import PhotosUI
import UIKit

private let PetBg = Color(hex: 0xFFF5F7FA)
private let PetTextMain = Color(hex: 0xFF333333)
private let PetTextSub = Color(hex: 0xFF666666)
private let PetTextTip = Color(hex: 0xFF999999)
private let PetBorder = Color(hex: 0xFFE5E7EB)
private let PetDanger = Color(hex: 0xFFF56C6C)

private func toPetList(_ value: Any?) -> [JO] {
    (value as? [Any])?.compactMap { $0 as? JO } ?? []
}

private func petFormatDate(_ raw: String) -> String {
    if raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "" }
    let base = raw.components(separatedBy: "+").first ?? raw
    let fmts = ["yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm:ss"]
    let out = DateFormatter()
    out.locale = Locale(identifier: "en_US_POSIX")
    out.dateFormat = "yyyy-MM-dd"
    for f in fmts {
        let df = DateFormatter()
        df.locale = Locale(identifier: "en_US_POSIX")
        df.dateFormat = f
        df.timeZone = TimeZone(identifier: "UTC")
        if let d = df.date(from: base) { return out.string(from: d) }
    }
    return String(raw.prefix(10))
}

private func petTodayIso() -> String {
    let cal = Calendar.current
    let c = cal.dateComponents([.year, .month, .day], from: Date())
    return String(format: "%04d-%02d-%02dT00:00:00.000Z", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
}

// MARK: - 宠物档案列表

struct PetListScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("petList")
    @State private var pets: [JO] = []
    @State private var loading = true
    @State private var deleting: JO?
    @State private var loaded = false

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: PetBg) {
                ZStack {
                    if loading {
                        LoadingBox()
                    } else if pets.isEmpty {
                        VStack(spacing: 0) {
                            Text(t["emptyText"]).foregroundColor(PetTextSub).font(.system(size: rpxSp(30)))
                            Text(t["emptyTip"]).foregroundColor(PetTextTip).font(.system(size: rpxSp(26))).padding(.top, rpx(16))
                        }
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(pets.enumerated()), id: \.offset) { _, pet in
                                    petCard(pet).padding(.bottom, rpx(24))
                                }
                            }
                            .padding(.horizontal, rpx(30)).padding(.top, rpx(30))
                            .padding(.bottom, rpx(160) + safeAreaBottom)
                        }
                    }

                    // 悬浮新增按钮
                    ZStack {
                        Circle()
                            .fill(horizontalGradient([Primary, Color(hex: 0xFF7BB6FF)]))
                            .frame(width: rpx(110), height: rpx(110))
                            .shadow(color: Primary.opacity(0.45), radius: 8, x: 0, y: 4)
                        Text("+").foregroundColor(.white).font(.system(size: rpxSp(48), weight: .light))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, rpx(60)).padding(.bottom, rpx(60) + safeAreaBottom)
                    .contentShape(Rectangle())
                    .onTapGesture { router.push(.petAdd(id: "")) }
                }

                ConfirmDialog(show: deleting != nil, title: t["tip"],
                              message: t["confirmDelete"].replacingOccurrences(of: "{name}", with: deleting?.str("petName") ?? ""),
                              onConfirm: {
                                  guard let pet = deleting else { return }
                                  deleting = nil
                                  Task {
                                      do {
                                          _ = try await Api.delPet(pet.str("id"))
                                          toast(t["deleteSuccess"])
                                          await load()
                                      } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
                                  }
                              },
                              onDismiss: { deleting = nil })
            }
        }
        .task {
            if !loaded { loaded = true; await load() }
        }
    }

    private func load() async {
        loading = true
        do {
            pets = toPetList(try await Api.getPet())
            loading = false
        } catch {
            loading = false
            toast(error.apiMessage)
        }
    }

    private func petCard(_ pet: JO) -> some View {
        let male = pet.str("gender") == "male"
        return HStack(alignment: .top, spacing: 0) {
            Rectangle().fill(Primary).frame(width: rpx(6))
            HStack(alignment: .top, spacing: 0) {
                NetImage(pet.str("avatar"))
                    .frame(width: rpx(120), height: rpx(120))
                    .clipShape(RoundedRectangle(cornerRadius: rpx(16)))
                    .overlay(RoundedRectangle(cornerRadius: rpx(16)).stroke(Color(hex: 0xFFF0F0F0), lineWidth: rpx(2)))
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        Text(pet.str("petName")).font(.system(size: rpxSp(32), weight: .semibold)).foregroundColor(PetTextMain)
                        ZStack {
                            Circle().fill(male ? Color(hex: 0xFF409EFF) : Color(hex: 0xFFF56C6C)).frame(width: rpx(36), height: rpx(36))
                            Text(male ? "♂" : "♀").font(.system(size: rpxSp(24))).foregroundColor(.white)
                        }.padding(.leading, rpx(12))
                    }.padding(.bottom, rpx(12))
                    HStack(spacing: 0) {
                        Text(t["breedLabel"]).font(.system(size: rpxSp(26))).foregroundColor(PetTextSub).padding(.trailing, rpx(8))
                        Text(pet.str("breed")).font(.system(size: rpxSp(26))).foregroundColor(PetTextMain).padding(.trailing, rpx(8))
                    }.padding(.bottom, rpx(8))
                    HStack(spacing: 0) {
                        Text(t["ageLabel"]).font(.system(size: rpxSp(26))).foregroundColor(PetTextSub).padding(.trailing, rpx(8))
                        Text(pet.str("age")).font(.system(size: rpxSp(26))).foregroundColor(PetTextMain).padding(.trailing, rpx(8))
                        Text("|").font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFFE8E8E8)).padding(.horizontal, rpx(12))
                        Text(t["weightLabel"]).font(.system(size: rpxSp(26))).foregroundColor(PetTextSub).padding(.trailing, rpx(8))
                        Text("\(pet.str("weight"))kg").font(.system(size: rpxSp(26))).foregroundColor(PetTextMain).padding(.trailing, rpx(8))
                    }.padding(.bottom, rpx(8))
                    HStack(spacing: 0) {
                        Text(t["regionLabel"]).font(.system(size: rpxSp(26))).foregroundColor(PetTextSub).padding(.trailing, rpx(8))
                        Text("\(pet.str("province"))\(pet.str("city"))\(pet.str("district"))").font(.system(size: rpxSp(26))).foregroundColor(PetTextMain).padding(.trailing, rpx(8))
                    }.padding(.bottom, rpx(8))
                    HStack(spacing: 0) {
                        Text(t["personalityLabel"]).font(.system(size: rpxSp(26))).foregroundColor(PetTextSub).padding(.trailing, rpx(8))
                        Text(pet.str("personality")).font(.system(size: rpxSp(22))).foregroundColor(Primary)
                            .padding(.horizontal, rpx(12)).padding(.vertical, rpx(2))
                            .background(Primary.opacity(0.1)).clipShape(RoundedRectangle(cornerRadius: rpx(20)))
                    }
                }
                .padding(.leading, rpx(24))

                VStack(alignment: .trailing, spacing: 0) {
                    Spacer(minLength: 0)
                    PetActionButton(text: t["viewBtn"], color: Primary, background: Primary.opacity(0.1)) {
                        router.push(.petDetail(id: pet.str("id")))
                    }
                    Spacer(minLength: 0)
                    PetActionButton(text: t["deleteBtn"], color: Color(hex: 0xFFFF4D4F), background: Color(hex: 0xFFFF4D4F).opacity(0.1)) {
                        deleting = pet
                    }
                }
                .padding(.leading, rpx(20))
                .frame(minHeight: rpx(120))
            }
            .padding(rpx(30))
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
        .shadow(color: Primary.opacity(0.10), radius: 4, x: 0, y: 2)
    }
}

private struct PetActionButton: View {
    let text: String
    let color: Color
    let background: Color
    let onClick: () -> Void
    var body: some View {
        Button(action: onClick) {
            Text(text).font(.system(size: rpxSp(24))).foregroundColor(color)
                .frame(width: rpx(100), height: rpx(56))
                .background(background)
                .clipShape(RoundedRectangle(cornerRadius: rpx(28)))
        }.buttonStyle(.plain)
    }
}

// MARK: - 宠物档案详情

struct PetDetailScreen: View {
    @EnvironmentObject var router: Router
    let id: String
    private let t = T("pet")
    @State private var pet: JO?
    @State private var deworming: [JO] = []
    @State private var vaccine: [JO] = []
    @State private var bath: [JO] = []
    @State private var tab = 0
    @State private var loading = true
    @State private var deleting: JO?

    private var records: [JO] {
        switch tab {
        case 0: return deworming
        case 1: return vaccine
        default: return bath
        }
    }

    var body: some View {
        AppPage(title: t["title"], onBack: { router.back() }, background: PetBg) {
            if loading {
                LoadingBox()
            } else if let info = pet {
                ScrollView {
                    VStack(spacing: 0) {
                        PetDetailHeader(info: info, t: t) { router.push(.petAdd(id: id)) }

                        // Tab 切换
                        HStack(spacing: 0) {
                            ForEach(Array(["dewormingTab", "vaccineTab", "bathTab"].enumerated()), id: \.offset) { index, key in
                                let active = tab == index
                                Text(t[key])
                                    .font(.system(size: rpxSp(28), weight: active ? .semibold : .regular))
                                    .foregroundColor(active ? Primary : PetTextSub)
                                    .frame(maxWidth: .infinity).padding(.vertical, rpx(22))
                                    .background(active ? Primary.opacity(0.12) : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: rpx(14)))
                                    .contentShape(Rectangle())
                                    .onTapGesture { tab = index }
                            }
                        }
                        .padding(rpx(10))
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
                        .shadow(color: Color.black.opacity(0.08), radius: 3, x: 0, y: 2)
                        .padding(.horizontal, rpx(24)).padding(.vertical, rpx(24))

                        ForEach(Array(records.enumerated()), id: \.offset) { _, record in
                            PetRecordCard(record: record, tab: tab, t: t) { deleting = record }
                        }

                        Button(action: {
                            switch tab {
                            case 0: router.push(.petDeworming(petId: id))
                            case 1: router.push(.petVaccine(petId: id))
                            default: router.push(.petBath(petId: id))
                            }
                        }) {
                            Text(t["addRecord"]).foregroundColor(.white).font(.system(size: rpxSp(36)))
                                .frame(width: rpx(300), height: rpx(80))
                                .background(PrimaryDeep).clipShape(Capsule())
                        }.buttonStyle(.plain)
                        .padding(.top, rpx(150)).padding(.bottom, rpx(40) + safeAreaBottom)
                    }
                }
            }
        }
        .task(id: id) { await load() }
        .overlay {
            ConfirmDialog(show: deleting != nil, title: t["tip"], message: t["confirmDelete"],
                          onConfirm: {
                              guard let record = deleting else { return }
                              deleting = nil
                              Task {
                                  do {
                                      switch tab {
                                      case 0: _ = try await Api.delDeworming(record.str("id"))
                                      case 1: _ = try await Api.delVaccine(record.str("id"))
                                      default: _ = try await Api.delBath(record.str("id"))
                                      }
                                      toast(t["deleteSuccess"])
                                      await load()
                                  } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
                              }
                          },
                          onDismiss: { deleting = nil })
        }
    }

    private func load() async {
        loading = true
        if let data = try? await Api.getPet() {
            pet = toPetList(data).first { $0.str("id") == id }
        }
        if pet == nil {
            loading = false
            router.replaceTop(.petAdd(id: ""))
            return
        }
        async let d = try? await Api.getDeworming(["petProfileId": id])
        async let v = try? await Api.getVaccine(["petProfileId": id])
        async let b = try? await Api.getBath(["petProfileId": id])
        deworming = toPetList(await d)
        vaccine = toPetList(await v)
        bath = toPetList(await b)
        loading = false
    }
}

private struct PetDetailHeader: View {
    let info: JO
    let t: Section
    let onEdit: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button(action: onEdit) {
                    HStack(spacing: 0) {
                        NetImage(info.str("avatar"))
                            .frame(width: rpx(128), height: rpx(128))
                            .clipShape(Circle())
                            .background(Color.white)
                            .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: rpx(6)))
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 0) {
                                Text(info.str("petName")).font(.system(size: rpxSp(40), weight: .bold)).foregroundColor(.white)
                                Text(info.str("breed")).font(.system(size: rpxSp(24))).foregroundColor(.white)
                                    .padding(.horizontal, rpx(16)).padding(.vertical, rpx(6))
                                    .background(Color.white.opacity(0.25)).clipShape(RoundedRectangle(cornerRadius: rpx(24)))
                                    .padding(.leading, rpx(16))
                            }
                            Text("\(t["personalityLabel"])\(info.str("personality"))")
                                .font(.system(size: rpxSp(26))).foregroundColor(.white.opacity(0.9)).padding(.top, rpx(10))
                        }
                        .padding(.leading, rpx(24))
                        Spacer(minLength: 0)
                    }
                }.buttonStyle(.plain)
                Spacer(minLength: 0)
            }

            HStack(spacing: 0) {
                headerStat(t["genderLabel"], info.str("gender") == "male" ? t["male"] : t["female"])
                headerStat(t["ageLabel"], info.str("age"))
                headerStat(t["weightLabel"], "\(info.str("weight"))\(t["weightUnit"])")
                headerStat(t["sterilizedLabel"], info.int("sterilized") == 1 ? t["sterilized"] : t["notSterilized"])
            }.padding(.top, rpx(32))

            HStack(spacing: 0) {
                Text("📍").font(.system(size: rpxSp(26)))
                Text("\(info.str("province")) \(info.str("city")) \(info.str("district"))")
                    .font(.system(size: rpxSp(26))).foregroundColor(.white.opacity(0.9)).padding(.leading, rpx(8))
            }
            .frame(maxWidth: .infinity)
            .padding(.top, rpx(28))
        }
        .padding(.leading, rpx(32)).padding(.trailing, rpx(32))
        .padding(.top, rpx(60)).padding(.bottom, rpx(40))
        .background(horizontalGradient([Color(hex: 0xFF5EA1FF), Color(hex: 0xFF8CC5FF)]))
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: rpx(32), bottomTrailingRadius: rpx(32)))
        .shadow(color: Primary.opacity(0.3), radius: 6, x: 0, y: 3)
    }

    private func headerStat(_ k: String, _ v: String) -> some View {
        VStack(spacing: 0) {
            Text(k).font(.system(size: rpxSp(24))).foregroundColor(.white.opacity(0.8))
            Text(v).font(.system(size: rpxSp(30), weight: .semibold)).foregroundColor(.white).padding(.top, rpx(8))
        }.frame(maxWidth: .infinity)
    }
}

private struct PetRecordCard: View {
    let record: JO
    let tab: Int
    let t: Section
    let onDelete: () -> Void

    private var dates: [JO] {
        switch tab {
        case 0: return record.arr("dewormingDates")
        case 1: return record.arr("vaccineDates")
        default: return record.arr("bathDates")
        }
    }
    private var title: String {
        switch tab {
        case 0: return record.str("dewormingType") == "internal" ? t["internalDeworming"] : t["externalDeworming"]
        case 1:
            let k = record.str("vaccineType")
            let v = t[k]
            return v == k ? k : v
        default:
            let k = record.str("bathType")
            let v = t[k]
            return v == k ? k : v
        }
    }
    private var count: String {
        if tab == 1 { return "\(t["totalShots"])\(dates.count)\(t["shotsUnit"])" }
        return "\(t["totalTimes"])\(dates.count)\(t["timesUnit"])"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(title).font(.system(size: rpxSp(30), weight: .semibold)).foregroundColor(PetTextMain)
                Spacer()
                Text(count).font(.system(size: rpxSp(24))).foregroundColor(PetTextTip)
            }.padding(.bottom, rpx(28))

            ForEach(Array(dates.enumerated()), id: \.offset) { index, d in
                let last = index == dates.count - 1
                let seqText = tab == 1 ? "\(t["seqPrefix"])\(d.int("seq"))\(t["seqShot"])" : "\(t["seqPrefix"])\(d.int("seq"))\(t["seqTimes"])"
                HStack(alignment: .top, spacing: 0) {
                    // 时间轴
                    ZStack(alignment: .topLeading) {
                        if !last {
                            Rectangle().fill(Color(hex: 0xFFEEEEEE)).frame(width: rpx(2)).frame(maxHeight: .infinity)
                        }
                        ZStack {
                            Circle().fill(Primary.opacity(0.2)).frame(width: rpx(36), height: rpx(36))
                            Circle().fill(Primary).frame(width: rpx(20), height: rpx(20))
                        }
                        .padding(.top, rpx(8))
                        .offset(x: -rpx(10))
                    }
                    .frame(width: rpx(44))
                    .frame(minHeight: rpx(80))

                    VStack(alignment: .leading, spacing: 0) {
                        Text(seqText).font(.system(size: rpxSp(28), weight: .medium)).foregroundColor(PetTextMain)
                        Text(petFormatDate(d.str("date"))).font(.system(size: rpxSp(24))).foregroundColor(PetTextTip).padding(.top, rpx(10))
                    }
                    Spacer(minLength: 0)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, last ? 0 : rpx(36))
                .overlay(alignment: .bottomTrailing) {
                    NetImage("/subPages/static/delete.png")
                        .frame(width: rpx(30), height: rpx(30))
                        .padding(.trailing, rpx(20)).padding(.bottom, rpx(6))
                        .contentShape(Rectangle())
                        .onTapGesture { onDelete() }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(rpx(32))
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
        .shadow(color: Color.black.opacity(0.06), radius: 3, x: 0, y: 2)
        .padding(.horizontal, rpx(24)).padding(.bottom, rpx(24))
    }
}

// MARK: - 宠物档案编辑

struct PetAddScreen: View {
    @EnvironmentObject var router: Router
    let id: String
    private let t = T("petAdd")
    @State private var petName = ""
    @State private var breed = ""
    @State private var personality = ""
    @State private var gender = "male"
    @State private var sterilized = false
    @State private var age = ""
    @State private var weight = ""
    @State private var avatar = ""
    @State private var province = ""
    @State private var city = ""
    @State private var district = ""
    @State private var showRegion = false
    @State private var submitting = false
    @State private var photoItem: PhotosPickerItem?
    @State private var uploading = false

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: PetBg) {
                ZStack(alignment: .bottom) {
                    ScrollView {
                        VStack(spacing: 0) {
                            // 头像区域
                            VStack(spacing: 0) {
                                ZStack(alignment: .bottom) {
                                    ZStack {
                                        Circle().fill(Color(hex: 0xFFF0F0F0))
                                        if !avatar.isEmpty {
                                            NetImage(avatar).frame(width: rpx(160), height: rpx(160)).clipShape(Circle())
                                        }
                                        if uploading { ProgressView() }
                                    }
                                    .frame(width: rpx(160), height: rpx(160))
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white, lineWidth: rpx(6)))
                                    .shadow(color: Primary.opacity(0.3), radius: 6, x: 0, y: 3)

                                    Rectangle().fill(Color.black.opacity(0.45)).frame(height: rpx(44))
                                        .overlay(Text("📷").font(.system(size: rpxSp(24))))
                                }
                                .frame(width: rpx(160), height: rpx(160))
                                .clipShape(Circle())
                                .contentShape(Circle())
                                .onTapGesture { showPhotoPicker = true }
                                Text(t["avatarTip"]).font(.system(size: rpxSp(24))).foregroundColor(PetTextTip).padding(.top, rpx(16))
                            }
                            .padding(.top, rpx(50)).padding(.bottom, rpx(30))

                            // 基本信息
                            PetFormCard(title: t["basicInfo"]) {
                                PetFormRow(label: t["petNameLabel"], divider: true) {
                                    PetInput(value: $petName, placeholder: t["petNamePlaceholder"], maxLength: 20, width: nil)
                                }
                                PetFormRow(label: t["breedLabel"], divider: true) {
                                    PetInput(value: $breed, placeholder: t["breedPlaceholder"], maxLength: 20, width: nil)
                                }
                                PetFormRow(label: t["personalityLabel"], divider: false) {
                                    PetInput(value: $personality, placeholder: t["personalityPlaceholder"], maxLength: 30, width: nil)
                                }
                            }

                            // 属性信息
                            PetFormCard(title: t["attrInfo"]) {
                                PetFormRow(label: t["genderLabel"], divider: true) {
                                    HStack(spacing: 0) {
                                        genderChip("male", t["male"])
                                        genderChip("female", t["female"]).padding(.leading, rpx(20))
                                    }
                                }
                                PetFormRow(label: t["sterilizedLabel"], divider: true) {
                                    Toggle("", isOn: $sterilized).labelsHidden().tint(Primary).scaleEffect(0.85)
                                }
                                PetFormRow(label: t["ageLabel"], divider: true) {
                                    PetInput(value: $age, placeholder: t["agePlaceholder"], maxLength: 4, width: rpx(150), keyboard: .numberPad)
                                    Text(t["yearUnit"]).font(.system(size: rpxSp(26))).foregroundColor(PetTextSub).padding(.leading, rpx(10))
                                }
                                PetFormRow(label: t["weightLabel"], divider: false) {
                                    PetInput(value: $weight, placeholder: t["weightPlaceholder"], maxLength: 5, width: rpx(150), keyboard: .decimalPad)
                                    Text(t["weightUnit"]).font(.system(size: rpxSp(26))).foregroundColor(PetTextSub).padding(.leading, rpx(10))
                                }
                            }

                            // 地区
                            PetFormCard(title: t["regionTitle"]) {
                                PetFormRow(label: t["locationLabel"], divider: false, onClick: { showRegion = true }) {
                                    Text(province.isEmpty ? t["regionPlaceholder"] : "\(province) \(city) \(district)")
                                        .font(.system(size: rpxSp(28)))
                                        .foregroundColor(province.isEmpty ? Color(hex: 0xFFCCCCCC) : PetTextMain)
                                        .frame(maxWidth: .infinity, alignment: .trailing)
                                    Text("›").font(.system(size: rpxSp(36))).foregroundColor(Color(hex: 0xFFCCCCCC)).padding(.leading, rpx(12))
                                }
                            }
                        }
                        .padding(.bottom, rpx(180))
                    }

                    // 底部保存栏
                    VStack {
                        PrimaryButton(t["saveProfile"], height: rpx(88), fontSizeRpx: rpxSp(32), loading: submitting,
                                      background: Color.clear, action: save)
                            .background(horizontalGradient([Primary, Color(hex: 0xFF8CC5FF)]))
                            .clipShape(Capsule())
                            .shadow(color: Primary.opacity(0.3), radius: 6, x: 0, y: 3)
                    }
                    .padding(.horizontal, rpx(24)).padding(.vertical, rpx(24))
                    .background(Color.white)
                    .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: -2)
                }

                if showRegion {
                    RegionPickerDialog(onDismiss: { showRegion = false }) { p, c, d in
                        province = p; city = c; district = d
                        showRegion = false
                    }
                }
            }
        }
        .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { item in
            if let item = item { uploadAvatar(item) }
        }
        .task(id: id) {
            if !id.isEmpty, let data = try? await Api.getPet() {
                if let pet = toPetList(data).first(where: { $0.str("id") == id }) {
                    petName = pet.str("petName")
                    breed = pet.str("breed")
                    personality = pet.str("personality")
                    gender = pet.str("gender").isEmpty ? "male" : pet.str("gender")
                    sterilized = pet.int("sterilized") == 1
                    age = String(pet.str("age").components(separatedBy: "年").first ?? "")
                    weight = pet.str("weight")
                    avatar = pet.str("avatar")
                    province = pet.str("province")
                    city = pet.str("city")
                    district = pet.str("district")
                }
            }
        }
    }

    @State private var showPhotoPicker = false

    private func genderChip(_ value: String, _ label: String) -> some View {
        let active = gender == value
        return Text(label).font(.system(size: rpxSp(26))).foregroundColor(active ? .white : PetTextSub)
            .frame(width: rpx(80), height: rpx(56))
            .background(active ? Primary : PetBg)
            .clipShape(RoundedRectangle(cornerRadius: rpx(28)))
            .contentShape(Rectangle())
            .onTapGesture { gender = value }
    }

    private func uploadAvatar(_ item: PhotosPickerItem) {
        photoItem = nil
        uploading = true
        Task {
            guard let data = try? await item.loadTransferable(type: Data.self) else { uploading = false; toast("上传失败"); return }
            do {
                let name = "\(Int(Date().timeIntervalSince1970 * 1000)).jpg"
                let res = try await Api.getOss(name)
                let url = asJO(res)?.str("url") ?? ""
                if !url.isEmpty {
                    let ok = await Http.putBinary(url, data)
                    if ok {
                        avatar = url.components(separatedBy: "?").first ?? url
                    } else { toast("上传失败") }
                } else { toast("上传失败") }
            } catch { toast("上传失败") }
            uploading = false
        }
    }

    private func save() {
        if submitting { return }
        if petName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast(t["nameRequired"]); return }
        if breed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast(t["breedRequired"]); return }
        guard let ageVal = Double(age), ageVal > 0 else { toast(t["ageInvalid"]); return }
        guard let weightVal = Double(weight), weightVal > 0 else { toast(t["weightInvalid"]); return }
        if province.isEmpty { toast(t["regionRequired"]); return }
        submitting = true
        Task {
            var params: JO = [
                "petName": petName.trimmingCharacters(in: .whitespacesAndNewlines),
                "avatar": avatar,
                "breed": breed.trimmingCharacters(in: .whitespacesAndNewlines),
                "gender": gender,
                "sterilized": sterilized ? 1 : 0,
                "age": "\(age)\(t["yearUnit"])",
                "weight": weightVal,
                "province": province,
                "city": city,
                "district": district,
                "personality": personality.trimmingCharacters(in: .whitespacesAndNewlines)
            ]
            if !id.isEmpty { params["id"] = id }
            do {
                _ = try await Api.addPet(params)
                submitting = false
                toast(t["saveSuccess"])
                router.back()
            } catch {
                submitting = false
                toast(error.apiMessage)
            }
        }
    }
}

private struct PetFormCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: rpxSp(28), weight: .semibold)).foregroundColor(PetTextMain)
                .padding(.top, rpx(28)).padding(.bottom, rpx(20))
            Rectangle().fill(Color(hex: 0xFFF0F0F0)).frame(height: rpx(1))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, rpx(32))
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
        .shadow(color: Color.black.opacity(0.06), radius: 3, x: 0, y: 2)
        .padding(.horizontal, rpx(24)).padding(.bottom, rpx(24))
    }
}

private struct PetFormRow<Content: View>: View {
    let label: String
    var divider: Bool = true
    var onClick: (() -> Void)? = nil
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(label).font(.system(size: rpxSp(28))).foregroundColor(PetTextMain).frame(width: rpx(160), alignment: .leading)
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    content()
                }
                .frame(maxWidth: .infinity)
            }
            .frame(minHeight: rpx(96))
            .contentShape(Rectangle())
            .onTapGesture { onClick?() }
            if divider {
                Rectangle().fill(Color(hex: 0xFFF5F5F5)).frame(height: rpx(1))
            }
        }
    }
}

private struct PetInput: View {
    @Binding var value: String
    let placeholder: String
    var maxLength: Int = 100
    var width: CGFloat? = nil
    var keyboard: UIKeyboardType = .default

    var body: some View {
        TextField("", text: Binding(get: { value }, set: { value = String($0.prefix(maxLength)) }))
            .font(.system(size: rpxSp(28)))
            .foregroundColor(PetTextMain)
            .multilineTextAlignment(.trailing)
            .keyboardType(keyboard)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled(true)
            .frame(width: width, alignment: .trailing)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: .trailing)
            .overlay(alignment: .trailing) {
                if value.isEmpty {
                    Text(placeholder).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFFCCCCCC)).lineLimit(1)
                        .allowsHitTesting(false)
                }
            }
    }
}

// MARK: - 地区选择（读取 Resources/pca.json）

struct RegionPickerDialog: View {
    let onDismiss: () -> Void
    let onSelected: (String, String, String) -> Void

    @State private var provinces: [String] = []
    @State private var pIndex = 0
    @State private var cIndex = 0
    @State private var dIndex = 0
    @State private var cityMap: [String: [String]] = [:]
    @State private var districtMap: [String: [String: [String]]] = [:]

    private var cities: [String] { cityMap[provinces[safe: pIndex] ?? ""] ?? [] }
    private var districts: [String] { districtMap[provinces[safe: pIndex] ?? ""]?[cities[safe: cIndex] ?? ""] ?? [] }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { onDismiss() }
            VStack(alignment: .leading, spacing: 0) {
                Text("选择地区").font(.system(size: 15, weight: .bold)).foregroundColor(TextMain)
                HStack(alignment: .top, spacing: 0) {
                    pickerColumn(provinces, selection: pIndex) { i in
                        pIndex = i; cIndex = 0; dIndex = 0
                    }
                    pickerColumn(cities, selection: cIndex) { i in
                        cIndex = i; dIndex = 0
                    }
                    pickerColumn(districts, selection: dIndex) { i in
                        dIndex = i
                    }
                }
                .frame(height: 240)
                .padding(.top, 8)

                HStack(spacing: 0) {
                    Spacer()
                    Button(action: onDismiss) {
                        Text("取消").font(.system(size: 14)).foregroundColor(PetTextSub)
                    }.buttonStyle(.plain)
                    Button(action: {
                        onSelected(provinces[safe: pIndex] ?? "", cities[safe: cIndex] ?? "", districts[safe: dIndex] ?? "")
                    }) {
                        Text("确定").font(.system(size: 14)).foregroundColor(Primary)
                    }.buttonStyle(.plain).padding(.leading, 24)
                }.padding(.top, 10)
            }
            .padding(14)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 30)
        }
        .onAppear { loadData() }
    }

    private func pickerColumn(_ items: [String], selection: Int, onTap: @escaping (Int) -> Void) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { i, name in
                    Text(name).font(.system(size: 12)).foregroundColor(selection == i ? Primary : PetTextMain)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 7)
                        .contentShape(Rectangle())
                        .onTapGesture { onTap(i) }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func loadData() {
        if !provinces.isEmpty { return }
        var url = Bundle.main.url(forResource: "pca", withExtension: "json")
        if url == nil { url = Bundle.main.url(forResource: "pca", withExtension: "json", subdirectory: "Resources") }
        guard let u = url, let raw = try? Data(contentsOf: u),
              let parsed = (try? JSONSerialization.jsonObject(with: raw)) as? JO else { return }
        let root = parsed
        provinces = asArray(root["provinces"]).map { asString($0) }
        if let c = root["cities"] as? [String: Any] {
            var m: [String: [String]] = [:]
            for (k, v) in c { m[k] = asArray(v).map { asString($0) } }
            cityMap = m
        }
        if let d = root["districts"] as? [String: Any] {
            var m: [String: [String: [String]]] = [:]
            for (pk, pv) in d {
                if let sub = pv as? [String: Any] {
                    var inner: [String: [String]] = [:]
                    for (ck, cv) in sub { inner[ck] = asArray(cv).map { asString($0) } }
                    m[pk] = inner
                }
            }
            districtMap = m
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - 记录新增（驱虫 / 疫苗 / 洗护）

struct PetRecordScreen: View {
    @EnvironmentObject var router: Router
    let petId: String
    let kind: String

    @State private var type = ""
    @State private var dates: [String] = []
    @State private var submitting = false
    @State private var pickerIndex: Int?
    @State private var pickerDate = Date()

    private var sectionName: String {
        kind == "vaccine" ? "vaccine" : (kind == "bath" ? "bath" : "deworming")
    }
    private var t: Section { T(sectionName) }
    private var dateKey: String {
        kind == "vaccine" ? "vaccineDates" : (kind == "bath" ? "bathDates" : "dewormingDates")
    }
    private var options: [String] {
        switch kind {
        case "vaccine": return ["domestic_quintuple", "domestic_triple", "imported_sextuple", "rabies", "miao_san_du", "cat_triple"]
        case "bath": return ["wash_dry", "dry_only"]
        default: return ["internal", "external"]
        }
    }
    private var typeLabel: String {
        kind == "vaccine" ? t["vaccineTypeLabel"] : (kind == "bath" ? t["bathTypeLabel"] : t["dewormingTypeLabel"])
    }
    private var typeIcon: String {
        kind == "vaccine" ? "💉" : (kind == "bath" ? "🛁" : "💊")
    }
    private var dateLabel: String {
        kind == "vaccine" ? t["vaccineDateLabel"] : (kind == "bath" ? t["bathDateLabel"] : t["dewormingDateLabel"])
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            AppPage(title: t["title"], onBack: { router.back() }, background: PetBg) {
                ZStack(alignment: .bottom) {
                    ScrollView {
                        VStack(spacing: 0) {
                            VStack(spacing: 0) {
                                // 类型选择
                                VStack(alignment: .leading, spacing: 0) {
                                    HStack(spacing: 0) {
                                        Text(typeIcon).font(.system(size: rpxSp(32))).padding(.trailing, rpx(12))
                                        Text(typeLabel.isEmpty ? t["title"] : typeLabel)
                                            .font(.system(size: rpxSp(30), weight: .medium)).foregroundColor(PetTextMain)
                                    }.padding(.bottom, rpx(24))

                                    if kind == "deworming" {
                                        HStack(spacing: rpx(20)) {
                                            ForEach(options, id: \.self) { v in
                                                PetDewormOption(text: t[v], active: type == v) { type = v }
                                            }
                                        }
                                    } else {
                                        let pairs = options.chunked(2)
                                        VStack(spacing: rpx(20)) {
                                            ForEach(Array(pairs.enumerated()), id: \.offset) { _, pair in
                                                HStack(alignment: .top, spacing: rpx(20)) {
                                                    ForEach(pair, id: \.self) { v in
                                                        let descKey = "\(v)_desc"
                                                        let desc = t[descKey]
                                                        PetTypeOption(name: t[v], desc: desc == descKey ? nil : desc, active: type == v) { type = v }
                                                    }
                                                    if pair.count == 1 { Color.clear.frame(maxWidth: .infinity) }
                                                }
                                            }
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, rpx(30))

                                Rectangle().fill(PetBorder).frame(height: rpx(1))

                                // 日期选择
                                VStack(alignment: .leading, spacing: 0) {
                                    HStack(spacing: 0) {
                                        Text("📅").font(.system(size: rpxSp(32))).padding(.trailing, rpx(12))
                                        Text(dateLabel).font(.system(size: rpxSp(30), weight: .medium)).foregroundColor(PetTextMain)
                                        Text(t["dateTip"]).font(.system(size: rpxSp(24))).foregroundColor(PetTextTip).padding(.leading, rpx(12))
                                    }.padding(.bottom, rpx(24))

                                    ForEach(Array(dates.enumerated()), id: \.offset) { index, value in
                                        HStack(spacing: 0) {
                                            HStack(spacing: 0) {
                                                Text("📆").font(.system(size: rpxSp(28))).padding(.trailing, rpx(16))
                                                Text(formatShowDate(value)).font(.system(size: rpxSp(28))).foregroundColor(PetTextMain)
                                                Spacer(minLength: 0)
                                                Text("›").font(.system(size: rpxSp(32))).foregroundColor(PetTextTip)
                                            }
                                            .padding(.horizontal, rpx(24))
                                            .frame(height: rpx(88))
                                            .background(PetBg)
                                            .clipShape(RoundedRectangle(cornerRadius: rpx(12)))
                                            .contentShape(Rectangle())
                                            .onTapGesture {
                                                pickerDate = petParseDate(value) ?? Date()
                                                pickerIndex = index
                                            }
                                            if dates.count > 1 {
                                                Button(action: { dates.remove(at: index) }) {
                                                    Text(t["deleteBtn"]).font(.system(size: rpxSp(26))).foregroundColor(PetDanger)
                                                        .padding(.horizontal, rpx(16)).frame(height: rpx(88))
                                                }.buttonStyle(.plain).padding(.leading, rpx(20))
                                            }
                                        }.padding(.bottom, rpx(20))
                                    }

                                    // 添加日期按钮
                                    Button(action: { dates.append(petTodayIso()) }) {
                                        HStack(spacing: 0) {
                                            Text("+").font(.system(size: rpxSp(32), weight: .medium)).foregroundColor(Primary).padding(.trailing, rpx(8))
                                            Text(t["addDateBtn"]).font(.system(size: rpxSp(28))).foregroundColor(Primary)
                                        }
                                        .frame(maxWidth: .infinity).frame(height: rpx(88))
                                        .background(
                                            RoundedRectangle(cornerRadius: rpx(12))
                                                .strokeBorder(Primary, style: StrokeStyle(lineWidth: rpx(2), dash: [12, 10]))
                                        )
                                        .contentShape(Rectangle())
                                    }.buttonStyle(.plain)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, rpx(30))
                            }
                            .padding(.horizontal, rpx(30))
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
                            .shadow(color: Color.black.opacity(0.06), radius: 3, x: 0, y: 2)
                            .padding(.top, rpx(30))
                        }
                        .padding(.horizontal, rpx(30))
                        .padding(.bottom, rpx(200) + safeAreaBottom + 80)
                    }

                    // 底部提交栏
                    VStack {
                        Button(action: submit) {
                            ZStack {
                                if submitting { ProgressView().tint(.white) }
                                else { Text(t["saveRecord"]).font(.system(size: rpxSp(32), weight: .medium)).foregroundColor(.white) }
                            }
                            .frame(maxWidth: .infinity).frame(height: rpx(92))
                            .background(horizontalGradient([Primary, Color(hex: 0xFF4A8EFF)]))
                            .clipShape(RoundedRectangle(cornerRadius: rpx(46)))
                        }.buttonStyle(.plain).disabled(submitting)
                    }
                    .padding(.horizontal, rpx(30)).padding(.vertical, rpx(20))
                    .background(Color.white)
                    .shadow(color: Color.black.opacity(0.08), radius: 4, x: 0, y: -2)
                }
            }
        }
        .overlay {
            if let idx = pickerIndex {
                ZStack(alignment: .bottom) {
                    Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { pickerIndex = nil }
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            Button(action: { pickerIndex = nil }) {
                                Text("取消").font(.system(size: 16)).foregroundColor(TextSub)
                            }.buttonStyle(.plain)
                            Spacer()
                            Text(dateLabel).font(.system(size: 16, weight: .bold)).foregroundColor(TextMain)
                            Spacer()
                            Button(action: {
                                let c = Calendar.current.dateComponents([.year, .month, .day], from: pickerDate)
                                if dates.indices.contains(idx) {
                                    dates[idx] = String(format: "%04d-%02d-%02dT00:00:00.000Z", c.year ?? 2026, c.month ?? 1, c.day ?? 1)
                                }
                                pickerIndex = nil
                            }) {
                                Text("确定").font(.system(size: 16)).foregroundColor(Primary)
                            }.buttonStyle(.plain)
                        }
                        .padding(.horizontal, 16).padding(.top, 14)
                        DatePicker("", selection: $pickerDate, displayedComponents: .date)
                            .datePickerStyle(.wheel)
                            .labelsHidden()
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                        Spacer().frame(height: safeAreaBottom + 8)
                    }
                    .background(Color.white)
                    .clipShape(TopRoundedShape(radius: 18))
                }
                .ignoresSafeArea(edges: .bottom)
                .zIndex(950)
            }
        }
        .onAppear {
            type = kind == "vaccine" ? "domestic_quintuple" : (kind == "bath" ? "wash_dry" : "internal")
            if dates.isEmpty { dates.append(petTodayIso()) }
        }
    }

    private func formatShowDate(_ raw: String) -> String {
        let formatted = petFormatDate(raw)
        if formatted.isEmpty { return t["datePlaceholder"] }
        if Store.langCode == "zh" {
            let parts = formatted.components(separatedBy: "-")
            if parts.count == 3 { return "\(parts[0])\(t["yearUnit"])\(parts[1])\(t["monthUnit"])\(parts[2])\(t["dayUnit"])" }
        }
        return formatted
    }

    private func petParseDate(_ raw: String) -> Date? {
        let base = raw.components(separatedBy: "+").first ?? raw
        let fmts = ["yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm:ss"]
        for f in fmts {
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.dateFormat = f
            df.timeZone = TimeZone(identifier: "UTC")
            if let d = df.date(from: base) { return d }
        }
        return nil
    }

    private func submit() {
        if petId.isEmpty { toast(t["missingPetId"]); return }
        if dates.isEmpty || dates.contains(where: { $0.isEmpty }) { toast(t["addDateTip"]); return }
        if submitting { return }
        submitting = true
        Task {
            var params: JO = ["petProfileId": Int(petId) ?? 0, dateKey: dates]
            switch kind {
            case "vaccine": params["vaccineType"] = type
            case "bath": params["bathType"] = type
            default: params["dewormingType"] = type
            }
            do {
                switch kind {
                case "vaccine": _ = try await Api.addVaccine(params)
                case "bath": _ = try await Api.addBath(params)
                default: _ = try await Api.addDeworming(params)
                }
                submitting = false
                toast(t["saveSuccess"])
                router.back()
            } catch {
                submitting = false
                toast(error.apiMessage)
            }
        }
    }
}

private struct PetDewormOption: View {
    let text: String
    let active: Bool
    let onClick: () -> Void
    var body: some View {
        Button(action: onClick) {
            Text(text).font(.system(size: rpxSp(28), weight: active ? .medium : .regular))
                .foregroundColor(active ? Primary : PetTextSub)
                .frame(maxWidth: .infinity).frame(height: rpx(88))
                .background(active ? Primary.opacity(0.08) : Color.white)
                .overlay(RoundedRectangle(cornerRadius: rpx(12)).stroke(active ? Primary : PetBorder, lineWidth: rpx(2)))
                .clipShape(RoundedRectangle(cornerRadius: rpx(12)))
                .overlay(alignment: .topTrailing) {
                    if active {
                        ZStack {
                            Circle().fill(Primary).frame(width: rpx(36), height: rpx(36))
                            Text("✓").foregroundColor(.white).font(.system(size: rpxSp(22)))
                        }.offset(x: rpx(10), y: -rpx(10))
                    }
                }
        }.buttonStyle(.plain)
    }
}

private struct PetTypeOption: View {
    let name: String
    let desc: String?
    let active: Bool
    let onClick: () -> Void
    var body: some View {
        Button(action: onClick) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    Text(name).font(.system(size: rpxSp(28), weight: .medium)).foregroundColor(active ? Primary : PetTextMain)
                    Spacer(minLength: 0)
                    if active {
                        ZStack {
                            Circle().fill(Primary).frame(width: rpx(36), height: rpx(36))
                            Text("✓").foregroundColor(.white).font(.system(size: rpxSp(22)))
                        }
                    }
                }
                if let desc = desc {
                    Text(desc).font(.system(size: rpxSp(22))).foregroundColor(PetTextTip).lineSpacing(rpx(9)).padding(.top, rpx(8))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(rpx(24))
            .background(active ? Primary.opacity(0.08) : Color.white)
            .overlay(RoundedRectangle(cornerRadius: rpx(16)).stroke(active ? Primary : PetBorder, lineWidth: rpx(2)))
            .clipShape(RoundedRectangle(cornerRadius: rpx(16)))
        }.buttonStyle(.plain)
    }
}