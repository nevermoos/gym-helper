import SwiftUI
import Charts

struct ChartsView: View {
    @StateObject private var viewModel = ChartsViewModel()

    private var total: Int { viewModel.points.reduce(0) { $0 + $1.count } }
    private var maxValue: Int { viewModel.points.map(\.count).max() ?? 0 }
    private var avg: Double { viewModel.points.isEmpty ? 0 : Double(total) / Double(viewModel.points.count) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    controlsCard
                    chartCard
                    summaryCard
                }
                .padding(16)
            }
            .navigationTitle("趋势")
            .navigationBarTitleDisplayMode(.large)
            .background(Theme.background.ignoresSafeArea())
            .task { await viewModel.load() }
        }
    }

    private var controlsCard: some View {
        Card {
            VStack(spacing: 12) {
                SegmentedControl(items: ChartMetric.allCases, selection: $viewModel.metric) { $0.rawValue }
                SegmentedControl(items: ChartRange.allCases, selection: $viewModel.range) { $0.rawValue }
            }
        }
    }

    private var chartCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: viewModel.metric.rawValue, icon: "chart.xyaxis.line")
                if viewModel.points.isEmpty {
                    EmptyHint(text: "暂无数据", icon: "chart.xyaxis.line")
                        .frame(height: 200)
                } else {
                    Chart {
                        ForEach(viewModel.points, id: \.date) { p in
                            AreaMark(
                                x: .value("日期", p.date),
                                y: .value(viewModel.metric.rawValue, p.count)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Theme.primary.opacity(0.35), Theme.primary.opacity(0.02)],
                                    startPoint: .top, endPoint: .bottom
                                )
                            )
                            LineMark(
                                x: .value("日期", p.date),
                                y: .value(viewModel.metric.rawValue, p.count)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(AppGradient.primary)
                            .lineStyle(StrokeStyle(lineWidth: 3))
                        }
                    }
                    .frame(height: 220)
                    .chartXAxis {
                        AxisMarks(values: .automatic) { value in
                            AxisGridLine().foregroundStyle(Color(.separator).opacity(0.4))
                            AxisValueLabel {
                                if let date = value.as(Date.self) {
                                    Text(date.formatted(viewModel.range.isMonthly ? .dateTime.month() : .dateTime.month().day()))
                                } else {
                                    EmptyView()
                                }
                            }
                        }
                    }
                    .chartYAxis {
                        AxisMarks { _ in
                            AxisGridLine().foregroundStyle(Color(.separator).opacity(0.4))
                        }
                    }
                }
            }
        }
    }

    private var summaryCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "数据概览", icon: "sum")
                HStack(spacing: 12) {
                    StatPill(label: "平均", value: avg.formattedNumberString(), unit: viewModel.metric == .steps ? "步" : "千卡")
                    StatPill(label: "总计", value: total.formatted(), unit: viewModel.metric == .steps ? "步" : "千卡")
                    StatPill(label: "最高", value: maxValue.formatted(), unit: viewModel.metric == .steps ? "步" : "千卡")
                }
            }
        }
    }
}

/// 概览小方块。
struct StatPill: View {
    let label: String
    let value: String
    let unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.footnote).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.titleMedium).foregroundStyle(Theme.textPrimary)
                Text(unit).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Theme.smallRadius, style: .continuous))
    }
}
