//
//  FavoritesView.swift
//  DictionaryApp
//
//  Created by Ayan Kharitonov on 5/9/26.
//

import SwiftUI
import UIKit

struct FavoritesView: View {
    @ObservedObject private var store = FavoritesStore.shared
    @State private var exportFile: ExportFile?
    @State private var exportFailed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    InkScreenHeader(label: "收藏") {
                        if !store.items.isEmpty {
                            Menu {
                                Button {
                                    export(.csv)
                                } label: {
                                    Label("Таблица CSV (Excel)", systemImage: "tablecells")
                                }
                                Button {
                                    export(.anki)
                                } label: {
                                    Label("Для Anki (TXT)", systemImage: "rectangle.stack")
                                }
                            } label: {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 20))
                                    .foregroundStyle(Ink.ink)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel("Экспорт избранного")
                        }
                    }
                    InkLargeTitle(text: "Избранное")
                        .padding(.top, 2)

                    if store.items.isEmpty {
                        InkEmptyState(
                            image: "InkEmptyStar",
                            title: "Избранных слов пока нет",
                            message: "Нажмите ☆ в карточке слова, и оно появится здесь"
                        )
                    } else {
                        InkSubtitle(text: InkText.words(store.items.count))
                            .padding(.top, 4)

                        LazyVStack(spacing: 0) {
                            ForEach(store.items) { saved in
                                let entry = saved.toEntry()
                                NavigationLink(destination: EntryDetailView(entry: entry)) {
                                    InkEntryRow(entry: entry)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 10)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
            }
            .background(Ink.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationTitle("Избранное")
            .sheet(item: $exportFile) { file in
                ShareSheet(items: [file.url])
                    .presentationDetents([.medium, .large])
            }
            .alert("Не удалось создать файл", isPresented: $exportFailed) {
                Button("ОК", role: .cancel) {}
            }
        }
    }

    private func export(_ format: FavoritesExport.Format) {
        do {
            exportFile = ExportFile(url: try FavoritesExport.makeFile(from: store.items, format: format))
        } catch {
            exportFailed = true
        }
    }

}
