import AppKit
import SwiftUI

public struct ContentView: View {
    @ObservedObject var project: CollageProject
    @ObservedObject private var updater = PliwCollageUpdateManager.shared
    @ObservedObject private var l10n = L10n.shared

    public init(project: CollageProject) {
        self.project = project
    }

    public var body: some View {
        VStack(spacing: 0) {
            topToolbar
            Divider()
            if let update = updater.availableUpdate {
                updateBanner(update)
                Divider()
            }
            HStack(spacing: 0) {
                SidebarControlsView(project: project)
                Divider()
                VStack(spacing: 0) {
                    CollageCanvasView(project: project)
                    Divider()
                    playbackBar
                }
                Divider()
                SlotInspectorView(project: project)
            }
        }
        .frame(minWidth: 960, minHeight: 660)
        .sheet(isPresented: $project.isExporting) {
            ExportProgressSheet(project: project)
        }
        .alert(l10n.t("ส่งออกวิดีโอเสร็จแล้ว!", "Video Export Complete!"), isPresented: Binding(
            get: { project.exportedURL != nil },
            set: { if !$0 { project.exportedURL = nil } }
        )) {
            Button(l10n.t("เปิดดูใน Finder", "Show in Finder")) {
                if let url = project.exportedURL {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                }
                project.exportedURL = nil
            }
            Button(l10n.t("ตกลง", "OK"), role: .cancel) {
                project.exportedURL = nil
            }
        } message: {
            if let url = project.exportedURL {
                Text(l10n.t("บันทึกไฟล์ที่ \(url.lastPathComponent) เรียบร้อยแล้ว พร้อมอัปโหลดลง TikTok / IG ได้เลย", "Saved \(url.lastPathComponent) — ready to share on TikTok / IG."))
            }
        }
        .alert(l10n.t("เกิดข้อผิดพลาด", "Error"), isPresented: Binding(
            get: { project.exportErrorMessage != nil },
            set: { if !$0 { project.exportErrorMessage = nil } }
        )) {
            Button(l10n.t("ตกลง", "OK"), role: .cancel) {
                project.exportErrorMessage = nil
            }
        } message: {
            Text(project.exportErrorMessage ?? "")
        }
    }

    private func updateBanner(_ update: PliwCollageReleaseMeta) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.down.circle.fill")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(l10n.t("มีเวอร์ชันใหม่พร้อมอัปเดต: Pliw Collage v\(update.latestVersion)", "Update Available: Pliw Collage v\(update.latestVersion)"))
                    .font(.subheadline.weight(.semibold))
                if let notes = update.releaseNotes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            Button {
                updater.installAvailableUpdate()
            } label: {
                Text(updater.isUpdating ? l10n.t("กำลังอัปเดต...", "Updating...") : l10n.t("อัปเดตเลย", "Update Now"))
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
            .disabled(updater.isUpdating)

            Button {
                updater.dismissBanner()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color.accentColor.opacity(0.1))
    }

    private var topToolbar: some View {
        HStack(spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.split.2x2.fill")
                    .font(.subheadline)
                    .foregroundStyle(Color.accentColor)
                Text("Pliw Collage")
                    .font(.headline)
                Text("v\(updater.currentVersion)")
                    .font(.caption2.monospacedDigit())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.14), in: Capsule())
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Aspect ratio selector
            HStack(spacing: 6) {
                ForEach(AspectRatioPreset.allCases) { preset in
                    let selected = project.aspectRatio == preset
                    Button {
                        project.aspectRatio = preset
                    } label: {
                        HStack(spacing: 5) {
                            Text(preset.title)
                                .font(.caption.bold())
                            Text(preset.subtitle)
                                .font(.caption2)
                                .foregroundStyle(selected ? .white.opacity(0.85) : .secondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            selected ? Color.accentColor : Color.secondary.opacity(0.14),
                            in: RoundedRectangle(cornerRadius: 7)
                        )
                        .foregroundStyle(selected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            if let msg = updater.statusMessage {
                Text(msg)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Button {
                l10n.language = (l10n.language == .th) ? .en : .th
            } label: {
                Text(l10n.language.shortLabel)
                    .font(.caption.monospaced().weight(.semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.secondary.opacity(0.14), in: Capsule())
            }
            .buttonStyle(.plain)
            .help(l10n.t("สลับภาษา (ไทย/EN)", "Switch Language (EN/TH)"))

            Button {
                updater.checkForUpdates(manual: true)
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.subheadline)
            }
            .buttonStyle(.borderless)
            .help(l10n.t("ตรวจสอบอัปเดต", "Check for Updates"))
            .disabled(updater.isChecking || updater.isUpdating)

            Button {
                project.presentExportPanel()
            } label: {
                Label("Export MP4", systemImage: "square.and.arrow.up.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!project.hasAnyVideo || project.isExporting)
            .keyboardShortcut("e", modifiers: [.command])
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var playbackBar: some View {
        HStack(spacing: 12) {
            Button {
                project.togglePlayPause()
            } label: {
                Image(systemName: project.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 28, height: 28)
                    .background(Color.accentColor.opacity(project.hasAnyVideo ? 0.18 : 0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(!project.hasAnyVideo)
            .keyboardShortcut(.space, modifiers: [])

            Text(CollageProject.formatTime(project.currentTime))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 54, alignment: .trailing)

            Slider(
                value: Binding(
                    get: { project.currentTime },
                    set: { newTime in
                        project.pause()
                        project.seek(to: newTime)
                    }
                ),
                in: 0...max(0.1, project.targetDuration)
            )
            .disabled(!project.hasAnyVideo)

            Text(CollageProject.formatTime(project.targetDuration))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 54, alignment: .leading)

            Text("\(Int(project.renderSize.width))×\(Int(project.renderSize.height))")
                .font(.caption2.monospacedDigit())
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.secondary.opacity(0.15), in: Capsule())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}

private struct ExportProgressSheet: View {
    @ObservedObject var project: CollageProject
    @ObservedObject private var l10n = L10n.shared

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "film.stack")
                .font(.system(size: 36))
                .foregroundStyle(Color.accentColor)

            Text(l10n.t("กำลังส่งออกวิดีโอคอลลาจ...", "Exporting collage video..."))
                .font(.headline)

            ProgressView(value: project.exportProgress, total: 1.0)
                .progressViewStyle(.linear)
                .frame(width: 280)

            Text("\(Int(project.exportProgress * 100))%  •  \(Int(project.renderSize.width))×\(Int(project.renderSize.height)) MP4 (H.264)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

            Button(l10n.t("ยกเลิก", "Cancel"), role: .cancel) {
                project.cancelExport()
            }
            .controlSize(.regular)
        }
        .padding(28)
        .frame(width: 360)
    }
}
