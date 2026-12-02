import SwiftUI
import KLAPCore

private struct TermChoice: Decodable {
    let Term: KLAPCore.Term
    let Current: Bool
}

struct TermSelector: View {
    @ObservedObject var model: AppModel
    @ViewState private var presented = false
    @ViewState private var choices: [TermChoice]?
    @ViewState private var failure: String?

    var body: some View {
        Button {
            choices = nil
            failure = nil
            presented = true
        } label: {
            HStack(spacing: 4) {
                Text(model.snapshot.timetable?.Term.label ?? "학기 선택")
                Image(systemName: "chevron.down")
            }.font(.caption)
        }
        .buttonStyle(.plain)
        .help("학기 선택")
        .accessibilityLabel("학기 선택")
        .disabled(model.busy || model.studying || model.downloadState.running || model.downloadScanning)
        .popover(isPresented: $presented) {
            VStack(alignment: .leading, spacing: 10) {
                Text("학기 선택").font(.headline)
                if let failure {
                    Text(failure).foregroundStyle(.secondary)
                    Button("다시 시도") { Task { await load() } }
                } else if let choices {
                    if choices.isEmpty { Text("선택할 수 있는 학기가 없습니다.") }
                    ScrollView {
                        VStack(alignment: .leading) {
                            ForEach(choices, id: \.Term.value) { choice in
                                Button {
                                    presented = false
                                    if !choice.Current {
                                        Task { await model.selectTerm(choice.Term.value) }
                                    }
                                } label: {
                                    HStack {
                                        Text(choice.Term.label)
                                        Spacer()
                                        if choice.Current { Image(systemName: "checkmark") }
                                    }.padding(5).contentShape(Rectangle())
                                }.buttonStyle(.plain)
                            }
                        }
                    }.frame(height: CGFloat(min(choices.count, 8)) * 32)
                } else {
                    ProgressView("학기 목록을 불러오는 중…")
                }
            }
            .padding().frame(width: 235)
            .task { await load() }
        }
    }

    @MainActor private func load() async {
        failure = nil
        choices = nil
        await model.perform(["Command": "term-list"]) { event in
            if event.kind == "result" { choices = try event.decode([TermChoice].self) }
        }
        if choices == nil { failure = model.error ?? "학기 목록을 불러오지 못했습니다." }
    }
}
