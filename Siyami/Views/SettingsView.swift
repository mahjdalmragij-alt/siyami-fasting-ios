import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: FastingStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var showPlanPicker = false
    @State private var showStagesSheet = false
    @State private var showClearAlert = false

    var body: some View {
        NavigationStack {
            Form {
                Section("المظهر") {
                    Picker("نمط الألوان", selection: $store.themeMode) {
                        ForEach(AppThemeMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("إعدادات الصيام والماء") {
                    Button {
                        showPlanPicker = true
                    } label: {
                        HStack {
                            Label("نظام الصيام الافتراضي", systemImage: "flame.fill")
                                .foregroundColor(AppTheme.primaryText(colorScheme))
                            Spacer()
                            Text(store.selectedPlan.title)
                                .foregroundColor(AppTheme.amber)
                                .fontWeight(.bold)
                        }
                    }

                    Stepper(
                        value: Binding(
                            get: { store.waterLog.goal },
                            set: { store.updateWaterGoal($0) }
                        ),
                        in: 4...20
                    ) {
                        HStack {
                            Label("هدف شرب الماء اليومي", systemImage: "drop.fill")
                            Spacer()
                            Text("\(store.waterLog.goal) أكواب")
                                .foregroundColor(AppTheme.sky)
                                .fontWeight(.semibold)
                        }
                    }
                }

                Section("الدليل") {
                    Button {
                        showStagesSheet = true
                    } label: {
                        HStack {
                            Label("مراحل الصيام في الجسم", systemImage: "sparkles")
                                .foregroundColor(AppTheme.primaryText(colorScheme))
                            Spacer()
                            Image(systemName: "chevron.left")
                                .font(.caption)
                                .foregroundColor(AppTheme.secondaryText(colorScheme))
                        }
                    }
                }

                Section("البيانات") {
                    Button(role: .destructive) {
                        showClearAlert = true
                    } label: {
                        Label("مسح سجل الصيام بالكامل", systemImage: "trash")
                    }
                    .disabled(store.records.isEmpty)
                }

                Section("عن التطبيق") {
                    HStack {
                        Text("التطبيق")
                        Spacer()
                        Text("صيامي — الصيام المتقطع")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("الإصدار")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("الإعدادات")
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showPlanPicker) {
                PlanPickerSheet()
            }
            .sheet(isPresented: $showStagesSheet) {
                StagesSheet(elapsedSeconds: 0)
            }
            .alert("مسح سجل الصيام؟", isPresented: $showClearAlert) {
                Button("إلغاء", role: .cancel) {}
                Button("مسح الكل", role: .destructive) {
                    store.clearAllRecords()
                }
            } message: {
                Text("سيتم حذف جميع جلسات الصيام المسجلة بشكل نهائي.")
            }
        }
    }
}
