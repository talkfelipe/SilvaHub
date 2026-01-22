//
//  FinanceView.swift
//  SilvaHub
//
//  Main finance view
//

import SwiftUI

struct FinanceView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: FinanceViewModel
    @State private var showingAddTransaction = false
    @State private var showingBudgetSettings = false
    @State private var selectedSegment = 0

    private var filteredTransactions: [Transaction] {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: viewModel.selectedMonth)
        let year = calendar.component(.year, from: viewModel.selectedMonth)

        return viewModel.transactions.filter { transaction in
            let transMonth = calendar.component(.month, from: transaction.date)
            let transYear = calendar.component(.year, from: transaction.date)
            return transMonth == month && transYear == year
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                MonthSelector(selectedMonth: $viewModel.selectedMonth, onChange: {
                    loadData()
                })

                SummaryCard(summary: viewModel.monthlySummary)
                    .padding()

                Picker("View", selection: $selectedSegment) {
                    Text("Transactions").tag(0)
                    Text("Budget").tag(1)
                    Text("Summary").tag(2)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)

                if viewModel.isLoading {
                    ProgressView()
                        .padding()
                } else {
                    TabView(selection: $selectedSegment) {
                        TransactionListView(
                            transactions: filteredTransactions,
                            onDelete: { transaction in
                                deleteTransaction(transaction)
                            }
                        )
                        .tag(0)

                        BudgetView(viewModel: viewModel)
                            .tag(1)

                        SummaryView(summary: viewModel.monthlySummary)
                            .tag(2)
                    }
                    .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                }
            }
            .navigationTitle("Finance")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: { showingAddTransaction = true }) {
                            Label("Add Transaction", systemImage: "plus.circle")
                        }
                        Button(action: { showingBudgetSettings = true }) {
                            Label("Set Budgets", systemImage: "slider.horizontal.3")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddTransaction) {
                AddTransactionView(viewModel: viewModel)
            }
            .sheet(isPresented: $showingBudgetSettings) {
                BudgetSettingsView(viewModel: viewModel)
            }
        }
    }

    private func loadData() {
        guard let familyId = authViewModel.currentUser?.familyId else { return }
        Task {
            await viewModel.loadMonthData(familyId: familyId)
        }
    }

    private func deleteTransaction(_ transaction: Transaction) {
        guard let transactionId = transaction.id else { return }
        Task {
            _ = await viewModel.deleteTransaction(transactionId: transactionId)
        }
    }
}

struct MonthSelector: View {
    @Binding var selectedMonth: Date
    let onChange: () -> Void

    var body: some View {
        HStack {
            Button(action: previousMonth) {
                Image(systemName: "chevron.left")
            }

            Spacer()

            Text(selectedMonth, format: .dateTime.month(.wide).year())
                .font(.headline)

            Spacer()

            Button(action: nextMonth) {
                Image(systemName: "chevron.right")
            }
        }
        .padding()
        .background(Color(.systemGray6))
    }

    private func previousMonth() {
        selectedMonth = Calendar.current.date(byAdding: .month, value: -1, to: selectedMonth) ?? selectedMonth
        onChange()
    }

    private func nextMonth() {
        selectedMonth = Calendar.current.date(byAdding: .month, value: 1, to: selectedMonth) ?? selectedMonth
        onChange()
    }
}

struct SummaryCard: View {
    let summary: MonthlyFinanceSummary

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Income")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("$\(summary.totalIncome, specifier: "%.2f")")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                }

                Spacer()

                VStack(alignment: .trailing) {
                    Text("Expenses")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("$\(summary.totalExpense, specifier: "%.2f")")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.red)
                }
            }

            Divider()

            HStack {
                Text("Balance")
                    .font(.headline)
                Spacer()
                Text("$\(summary.balance, specifier: "%.2f")")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(summary.balance >= 0 ? .green : .red)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct TransactionListView: View {
    let transactions: [Transaction]
    let onDelete: (Transaction) -> Void

    var body: some View {
        ScrollView {
            if transactions.isEmpty {
                VStack {
                    Image(systemName: "dollarsign.circle")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                        .padding()
                    Text("No transactions yet")
                        .foregroundColor(.gray)
                }
                .padding(.top, 40)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(transactions) { transaction in
                        TransactionRow(transaction: transaction, onDelete: onDelete)
                    }
                }
                .padding()
            }
        }
    }
}

struct TransactionRow: View {
    let transaction: Transaction
    let onDelete: (Transaction) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .foregroundColor(transaction.type == .income ? .green : .red)
                .frame(width: 40, height: 40)
                .background(Color(.systemGray6))
                .cornerRadius(8)

            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.description)
                    .font(.headline)

                HStack {
                    Text(transaction.category)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("•")
                        .foregroundColor(.secondary)

                    Text(transaction.date, style: .date)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing) {
                Text("\(transaction.type == .income ? "+" : "-")$\(transaction.amount, specifier: "%.2f")")
                    .font(.headline)
                    .foregroundColor(transaction.type == .income ? .green : .red)

                Text(transaction.createdByName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
        .contextMenu {
            Button(role: .destructive) {
                onDelete(transaction)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    private var iconName: String {
        if transaction.type == .income {
            if let category = IncomeCategory(rawValue: transaction.category) {
                return category.icon
            }
        } else {
            if let category = ExpenseCategory(rawValue: transaction.category) {
                return category.icon
            }
        }
        return "dollarsign.circle"
    }
}
