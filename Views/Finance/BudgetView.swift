//
//  BudgetView.swift
//  SilvaHub
//
//  Budget tracking view
//

import SwiftUI

struct BudgetView: View {
    @ObservedObject var viewModel: FinanceViewModel

    var body: some View {
        ScrollView {
            if viewModel.budgets.isEmpty {
                VStack {
                    Image(systemName: "chart.pie")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                        .padding()
                    Text("No budgets set")
                        .foregroundColor(.gray)
                    Text("Tap + to set budgets for categories")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.top, 40)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(ExpenseCategory.allCases, id: \.self) { category in
                        if let budget = viewModel.getBudgetForCategory(category.rawValue) {
                            BudgetRow(
                                category: category,
                                budget: budget,
                                spent: viewModel.getSpentForCategory(category.rawValue)
                            )
                        }
                    }
                }
                .padding()
            }
        }
    }
}

struct BudgetRow: View {
    let category: ExpenseCategory
    let budget: Budget
    let spent: Double

    private var progress: Double {
        guard budget.monthlyLimit > 0 else { return 0 }
        return min(spent / budget.monthlyLimit, 1.0)
    }

    private var isOverBudget: Bool {
        spent > budget.monthlyLimit
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: category.icon)
                    .foregroundColor(.blue)

                Text(category.rawValue)
                    .font(.headline)

                Spacer()

                VStack(alignment: .trailing) {
                    Text("$\(spent, specifier: "%.2f") / $\(budget.monthlyLimit, specifier: "%.2f")")
                        .font(.subheadline)
                        .foregroundColor(isOverBudget ? .red : .primary)

                    Text("\(Int(progress * 100))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            ProgressView(value: progress)
                .tint(progressColor)

            if isOverBudget {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.red)
                        .font(.caption)
                    Text("Over budget by $\(spent - budget.monthlyLimit, specifier: "%.2f")")
                        .font(.caption)
                        .foregroundColor(.red)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }

    private var progressColor: Color {
        if isOverBudget {
            return .red
        } else if progress > 0.8 {
            return .orange
        } else {
            return .green
        }
    }
}

struct BudgetSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: FinanceViewModel

    @State private var budgetAmounts: [String: String] = [:]

    var body: some View {
        NavigationView {
            Form {
                Section("Set Monthly Budgets") {
                    ForEach(ExpenseCategory.allCases, id: \.self) { category in
                        HStack {
                            Image(systemName: category.icon)
                                .foregroundColor(.blue)
                                .frame(width: 30)

                            Text(category.rawValue)

                            Spacer()

                            Text("$")

                            TextField("0", text: Binding(
                                get: { budgetAmounts[category.rawValue] ?? "" },
                                set: { budgetAmounts[category.rawValue] = $0 }
                            ))
                            .keyboardType(.decimalPad)
                            .frame(width: 80)
                            .multilineTextAlignment(.trailing)
                        }
                    }
                }
            }
            .navigationTitle("Set Budgets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveBudgets()
                    }
                }
            }
            .onAppear {
                loadCurrentBudgets()
            }
        }
    }

    private func loadCurrentBudgets() {
        for category in ExpenseCategory.allCases {
            if let budget = viewModel.getBudgetForCategory(category.rawValue) {
                budgetAmounts[category.rawValue] = String(format: "%.0f", budget.monthlyLimit)
            }
        }
    }

    private func saveBudgets() {
        guard let familyId = authViewModel.currentUser?.familyId else {
            return
        }

        Task {
            for (category, amountString) in budgetAmounts {
                if let amount = Double(amountString), amount > 0 {
                    _ = await viewModel.setBudget(familyId: familyId, category: category, amount: amount)
                }
            }
            dismiss()
        }
    }
}

struct SummaryView: View {
    let summary: MonthlyFinanceSummary

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Income Breakdown")
                        .font(.headline)
                        .padding(.horizontal)

                    if summary.incomeByCategory.isEmpty {
                        Text("No income recorded")
                            .foregroundColor(.gray)
                            .padding()
                    } else {
                        ForEach(Array(summary.incomeByCategory.sorted(by: { $0.value > $1.value })), id: \.key) { category, amount in
                            CategoryBreakdownRow(
                                category: category,
                                amount: amount,
                                total: summary.totalIncome,
                                color: .green
                            )
                        }
                        .padding(.horizontal)
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Expense Breakdown")
                        .font(.headline)
                        .padding(.horizontal)

                    if summary.expensesByCategory.isEmpty {
                        Text("No expenses recorded")
                            .foregroundColor(.gray)
                            .padding()
                    } else {
                        ForEach(Array(summary.expensesByCategory.sorted(by: { $0.value > $1.value })), id: \.key) { category, amount in
                            CategoryBreakdownRow(
                                category: category,
                                amount: amount,
                                total: summary.totalExpense,
                                color: .red
                            )
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
        }
    }
}

struct CategoryBreakdownRow: View {
    let category: String
    let amount: Double
    let total: Double
    let color: Color

    private var percentage: Double {
        guard total > 0 else { return 0 }
        return (amount / total) * 100
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(category)
                    .font(.subheadline)

                Spacer()

                Text("$\(amount, specifier: "%.2f")")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Text("(\(percentage, specifier: "%.1f")%)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ProgressView(value: percentage / 100)
                .tint(color)
        }
        .padding(.vertical, 4)
    }
}
