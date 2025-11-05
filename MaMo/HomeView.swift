//
//  HomeView.swift
//  MaMo
//
//  Redesigned + Categories/Templates panels + Rename
//

import SwiftUI

// MARK: - Design System
private enum Palette {
    static let surface = Color(uiColor: .secondarySystemBackground)
    static let surfaceSoft = Color(uiColor: .systemGray6)
    static let stroke = Color(uiColor: .systemGray4)
    static let primaryText = Color.primary
    static let subtleText = Color.secondary
}

private struct SoftCard<R: Shape>: View {
    var shape: R
    var body: some View {
        shape
            .fill(Palette.surface)
            .overlay(shape.stroke(Palette.stroke.opacity(0.6), lineWidth: 0.5))
    }
}

// MARK: - Models aligned with your app
struct Category: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
}

// MARK: - Simple User Settings (example)
final class UserSettings: ObservableObject {
    @Published var timeZoneIdentifier: String = TimeZone.current.identifier
    @Published var monthStartDay: Int = 1
    @Published var prefersRightHandMode: Bool = true
}

// MARK: - ViewModel
final class HomeViewModel: ObservableObject {
    @Published var amountText: String = ""
    @Published var selectedCategory: Category?
    @Published var note: String = ""
    @Published var saveAsTemplate: Bool = false
    @Published var date: Date = Date()
    @Published var timezoneIdentifier: String

    // Stores
    @ObservedObject var txStore = TransactionStore.shared
    @ObservedObject var tplStore = TemplateStore.shared

    init(userSettings: UserSettings) {
        self.timezoneIdentifier = userSettings.timeZoneIdentifier
    }

    // 快捷分类（可自定义/持久化）
    @Published var categories: [Category] = [
        Category(name: "Food", icon: "fork.knife", color: .red),
        Category(name: "Transport", icon: "car.fill", color: .orange),
        Category(name: "Groceries", icon: "cart.fill", color: .green),
        Category(name: "Entertainment", icon: "gamecontroller.fill", color: .purple),
        Category(name: "Bills", icon: "doc.plaintext", color: .blue),
        Category(name: "Other", icon: "ellipsis", color: .gray),
        Category(name: "Coffee", icon: "cup.and.saucer.fill", color: .brown),
        Category(name: "Health", icon: "cross.case.fill", color: .pink),
        Category(name: "Gift", icon: "gift.fill", color: .teal)
    ]

    var amountDecimal: Decimal? { Decimal(string: amountText) }

    func appendDigit(_ d: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if amountText == "0" && d == "0" { return }
        if amountText.contains(".") {
            let parts = amountText.split(separator: ".")
            if parts.count == 2, parts[1].count >= 2 { return }
        }
        amountText.append(d)
    }

    func appendDecimalPoint() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if amountText.isEmpty { amountText = "0." ; return }
        if !amountText.contains(".") { amountText.append(".") }
    }

    func backspaceOnce() {
        guard !amountText.isEmpty else { return }
        amountText.removeLast()
    }

    func clearAmount() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        amountText = ""
    }

    func saveTransaction() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let dto: CategoryDTO? = selectedCategory.map {
            CategoryDTO(name: $0.name, icon: $0.icon, colorName: colorName($0.color))
        }
        let tx = Transaction(
            id: UUID(),
            amountText: amountText.isEmpty ? "0" : amountText,
            category: dto,
            note: note,
            date: date,
            timezoneIdentifier: timezoneIdentifier
        )
        txStore.add(tx)

        if saveAsTemplate {
            let title = note.isEmpty ? (selectedCategory?.name ?? "Template") : note
            let tpl = TransactionTemplate(
                id: UUID(),
                title: title,
                amountText: amountText.isEmpty ? "0" : amountText,
                category: dto,
                note: note
            )
            tplStore.add(tpl)
        }

        amountText = ""
        note = ""
        saveAsTemplate = false
        selectedCategory = nil
    }

    func apply(template: TransactionTemplate) {
        amountText = template.amountText
        if let c = template.category {
            selectedCategory = Category(name: c.name, icon: c.icon, color: colorFromName(c.colorName))
        } else {
            selectedCategory = nil
        }
        note = template.note
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

// MARK: - HomeView
struct HomeView: View {
    @EnvironmentObject var userSettings: UserSettings
    @StateObject private var vm: HomeViewModel

    init() {
        _vm = StateObject(wrappedValue: HomeViewModel(userSettings: UserSettings()))
    }

    var body: some View {
        ZStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    amountCard
                    dateTimeCard
                    templateRow
                    Color.clear.frame(height: 160) // 给键盘留空间
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
        }
        .tint(.black)
        .onAppear { vm.timezoneIdentifier = userSettings.timeZoneIdentifier }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            IntegratedKeyboard(
                vm: vm,
                prefersRightHand: userSettings.prefersRightHandMode
            )
            .padding(.bottom, -20) // 上移避开自定义 Tab
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Add Transaction")
                    .font(.title2).fontWeight(.semibold)
                Text(vm.date.formatted(date: .abbreviated, time: .shortened) + " • " +
                     (TimeZone(identifier: vm.timezoneIdentifier)?.abbreviation() ?? ""))
                    .font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Button {
                userSettings.prefersRightHandMode.toggle()
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: userSettings.prefersRightHandMode ? "hand.draw.fill" : "hand.draw")
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .padding(8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private var amountCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Amount").font(.caption).foregroundColor(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("$").font(.title2).foregroundColor(.secondary)
                Text(vm.amountText.isEmpty ? "0" : vm.amountText)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Spacer()
                Button(action: vm.clearAmount) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2).foregroundColor(.secondary)
                }
            }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.15)))
        }
    }

    private var dateTimeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Date & Time")
                .font(.caption).foregroundColor(.secondary)
            HStack(spacing: 12) {
                DatePicker("",
                           selection: $vm.date,
                           displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
                Spacer(minLength: 8)
                Button {
                    vm.timezoneIdentifier = TimeZone.current.identifier
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "clock")
                        Text(TimeZone(identifier: vm.timezoneIdentifier)?.abbreviation() ?? "TZ")
                            .font(.subheadline).fontWeight(.medium)
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                }
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.15)))
        }
    }

    private var templateRow: some View {
        HStack(spacing: 12) {
            Toggle(isOn: $vm.saveAsTemplate) {
                Label("Save as template", systemImage: "bookmark.fill")
            }
            .toggleStyle(SwitchToggleStyle(tint: .accentColor))

            Spacer()

            NavigationLink(destination: NoteInlineEditor(text: $vm.note)) {
                Label(vm.note.isEmpty ? "Add a note" : "Edit note", systemImage: "square.and.pencil")
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 12)
                    .background(.ultraThinMaterial, in: Capsule())
            }
        }
    }
}

// MARK: - Note Editor
private struct NoteInlineEditor: View {
    @Binding var text: String
    var body: some View {
        VStack {
            TextEditor(text: $text)
                .padding()
        }
        .navigationTitle("Note")
        .navigationBarTitleDisplayMode(.inline)
        .tint(.black)
    }
}

// MARK: - Integrated Keyboard
private struct IntegratedKeyboard: View {
    @ObservedObject var vm: HomeViewModel
    var prefersRightHand: Bool

    // 哪个面板展开
    private enum Panel { case none, categories, templates }
    @State private var openPanel: Panel = .none

    // rename sheet
    @State private var renamingTemplate: TransactionTemplate?
    @State private var renameText: String = ""
    @State private var showRenameSheet = false

    @State private var deleteTimer: Timer?

    var body: some View {
        VStack(spacing: 0) {
            // 顶部控制条：Categories / Templates / Save
            HStack(spacing: 10) {
                if !prefersRightHand { saveButton }

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
                        openPanel = (openPanel == .categories) ? .none : .categories
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: vm.selectedCategory?.icon ?? "square.grid.3x2")
                        Text(vm.selectedCategory?.name ?? "Categories")
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white, in: Capsule())
                    .overlay(Capsule().stroke(Color.secondary.opacity(0.12)))
                }

                // 新增：Templates 按钮（与 Categories、Save 同级）
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.9)) {
                        openPanel = (openPanel == .templates) ? .none : .templates
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "bookmark")
                        
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 10)
                    .background(Color.white, in: Capsule())
                    .overlay(Capsule().stroke(Color.secondary.opacity(0.12)))
                }

                Spacer(minLength: 10)

                if prefersRightHand { saveButton }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(WhiteKeyboardBackground())

            // 面板：Categories
            if openPanel == .categories {
                CategoriesPanel(
                    categories: vm.categories,
                    onSelect: { cat in
                        vm.selectedCategory = cat
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.95)) {
                            openPanel = .none // ✅ 选择后自动收起
                        }
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .background(WhiteKeyboardBackground())
            }

            // 面板：Templates（单独的上拉抽屉）
            if openPanel == .templates {
                TemplatesPanel(
                    templates: vm.tplStore.templates,
                    apply: { tpl in
                        vm.apply(template: tpl)
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.95)) {
                            openPanel = .none // ✅ 选择后自动收起
                        }
                    },
                    rename: { tpl in
                        renamingTemplate = tpl
                        renameText = tpl.title
                        showRenameSheet = true
                    },
                    delete: { tpl in
                        vm.tplStore.remove(tpl.id)
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .background(WhiteKeyboardBackground())
            }

            // Keypad
            keypad
                .background(WhiteKeyboardBackground())
        }
        .padding(.bottom, 40)
        .sheet(isPresented: $showRenameSheet) {
            RenameTemplateSheet(
                currentName: $renameText,
                onCancel: { showRenameSheet = false },
                onSave: {
                    guard let tpl = renamingTemplate else { return }
                    // 简易更新：删除原模板 -> 以新名称重建
                    vm.tplStore.remove(tpl.id)
                    let newTpl = TransactionTemplate(
                        id: UUID(),
                        title: renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? tpl.title : renameText,
                        amountText: tpl.amountText,
                        category: tpl.category,
                        note: tpl.note
                    )
                    vm.tplStore.add(newTpl)
                    showRenameSheet = false
                }
            )
            .presentationDetents([.height(220)])
        }
    }

    // MARK: Save Button
    private var saveButton: some View {
        Button {
            vm.saveTransaction()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text("Save").fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(
                Capsule().fill(Color.accentColor)
                    .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
            )
        }
        .disabled(vm.amountText.isEmpty || vm.amountText == "0" || vm.selectedCategory == nil)
        .opacity((vm.amountText.isEmpty || vm.amountText == "0" || vm.selectedCategory == nil) ? 0.6 : 1)
    }

    // MARK: Keypad
    private var keypad: some View {
        VStack(spacing: 8) {
            row(["1","2","3"])
            row(["4","5","6"])
            row(["7","8","9"])
            HStack(spacing: 8) {
                key(label: ".") { vm.appendDecimalPoint() }
                key(label: "0") { vm.appendDigit("0") }
                key(system: "delete.left", press: {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    vm.backspaceOnce()
                    startAutoDelete()
                }, release: {
                    stopAutoDelete()
                })
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func row(_ digits: [String]) -> some View {
        HStack(spacing: 8) {
            ForEach(digits, id: \.self) { d in
                key(label: d) { vm.appendDigit(d) }
            }
        }
    }

    private func key(label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.12)))
                .foregroundColor(.primary)
        }
        .buttonStyle(PressedLiftStyle())
    }

    private func key(system: String, press: @escaping () -> Void, release: @escaping () -> Void) -> some View {
        Button(action: {}) {
            Image(systemName: system)
                .font(.system(size: 20, weight: .semibold))
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.secondary.opacity(0.12)))
                .foregroundColor(.primary)
        }
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.01)
                .onChanged { _ in press() }
                .onEnded { _ in release() }
        )
        .highPriorityGesture(
            DragGesture(minimumDistance: 0)
                .onEnded { _ in release() }
        )
        .buttonStyle(PressedLiftStyle())
    }

    private func startAutoDelete() {
        stopAutoDelete()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
            vm.backspaceOnce()
        }
    }
    private func stopAutoDelete() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }
}

// MARK: - Categories Panel
private struct CategoriesPanel: View {
    var categories: [Category]
    var onSelect: (Category) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
            ForEach(categories) { cat in
                Button {
                    onSelect(cat)
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: cat.icon).font(.headline)
                            .frame(width: 34, height: 34)
                            .background(cat.color.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Text(cat.name)
                            .font(.caption2)
                            .lineLimit(1)
                    }
                    .foregroundColor(.primary)
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.secondary.opacity(0.12)))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }
}

// MARK: - Templates Panel
private struct TemplatesPanel: View {
    var templates: [TransactionTemplate]
    var apply: (TransactionTemplate) -> Void
    var rename: (TransactionTemplate) -> Void
    var delete: (TransactionTemplate) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if templates.isEmpty {
                HStack {
                    Image(systemName: "bookmark")
                    Text("No templates yet")
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 16)
            } else {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(templates) { tpl in
                        Button {
                            apply(tpl)
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: tpl.category?.icon ?? "bookmark")
                                    .frame(width: 34, height: 34)
                                    .background(colorFromName(tpl.category?.colorName ?? "gray").opacity(0.18))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                Text(tpl.title)
                                    .font(.caption)
                                    .lineLimit(1)
                            }
                            .foregroundColor(.primary)
                            .padding(8)
                            .frame(maxWidth: .infinity)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.secondary.opacity(0.12)))
                        }
                        .contextMenu {
                            Button {
                                rename(tpl) // 打开重命名
                            } label: {
                                Label("Rename", systemImage: "pencil")
                            }
                            Button(role: .destructive) {
                                delete(tpl)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }
        }
    }
}

// MARK: - Rename Sheet
private struct RenameTemplateSheet: View {
    @Binding var currentName: String
    var onCancel: () -> Void
    var onSave: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Capsule().fill(Color.secondary.opacity(0.2)).frame(width: 36, height: 4).padding(.top, 8)
            Text("Rename Template").font(.headline)
            TextField("Template name", text: $currentName)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 16)
            HStack(spacing: 12) {
                Button("Cancel", action: onCancel)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.secondary.opacity(0.15)))
                Button("Save") {
                    onSave()
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 16)
            Spacer(minLength: 8)
        }
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - Keyboard Background
private struct WhiteKeyboardBackground: View {
    var body: some View {
        Rectangle()
            .fill(Color.white)
            .mask(RoundedCorner(radius: 24, corners: [.topLeft, .topRight]))
    }
}

private struct PressedLiftStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .shadow(color: .black.opacity(configuration.isPressed ? 0.02 : 0.06),
                    radius: configuration.isPressed ? 2 : 6, x: 0, y: configuration.isPressed ? 1 : 4)
            .animation(.spring(response: 0.25, dampingFraction: 0.9), value: configuration.isPressed)
    }
}

private struct RoundedCorner: Shape {
    var radius: CGFloat = 16
    var corners: UIRectCorner = .allCorners
    func path(in rect: CGRect) -> Path {
        let p = UIBezierPath(roundedRect: rect,
                             byRoundingCorners: corners,
                             cornerRadii: CGSize(width: radius, height: radius))
        return Path(p.cgPath)
    }
}

#Preview {
    HomeView()
        .environmentObject(UserSettings())
}
