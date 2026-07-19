import SwiftUI
import Charts

struct ChartsView: View {
    @StateObject private var viewModel = ChartsViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("指标", selection: $viewModel.metric) {
                        ForEach(ChartMetric.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    Picker("范围", selection: $viewModel.range) {
                        ForEach(ChartRange.allCases) { r in
                            Text(r.rawValue).tag(r)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    chartCard
                }
                .padding(.vertical)
            }
            .navigationTitle("趋势")
            .background(Theme.background.ignoresSafeArea())
            .task { await viewModel.load() }
            .onChange(of: viewModel.range) { _ in Task { await viewModel.load() } }
            .onChange(of: viewModel.metric) { _ in Task { await viewModel.load() } }
        }
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(viewModel.metric.rawValue)趋势").font(.titleMedium)
            if viewModel.points.isEmpty {
                Text("暂无数据")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 180)
            } else {
                Chart {
                    ForEach(viewModel.points) { point in
                        BarMark(
                            x: .value("日期", point.date, unit: viewModel.range.isMonthly ? .month : .day),
                            y: .value("数值", point.count)
                        )
                        .foregroundStyle(Theme.primary.gradient)
                    }
                }
                .frame(height: 220)
            }
        }
        .padding()
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
        .padding(.horizontal)
    }
}
