//
//  AddTransactionView.swift
//  SilvaHub
//
//  Add transaction view
//

import SwiftUI

struct AddTransactionView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    @ObservedObject var viewModel: FinanceViewModel

    @State private var type: TransactionType = .expense
    @State private var amount = ""
    @State private var description = ""
    @State private var selectedExpenseCategory: ExpenseCategory = .groceries
    @State private var selectedIncomeCategory: IncomeCategory = .salary
    @State private var date = Date()
    @State private var notes = ""

    var body: some View {
        NavigationView {
            Form {
                Section("Type") {
                    Picker("Transaction Type", selection: $type) {
                        Text("Expense").tag(TransactionType.expense)
                        Text("Income").tag(TransactionType.income)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }

                Section("Amount") {
                    HStack {
                        Text("$")
                            .font(.title2)
                        TextField("0.00", text: $amount)
                            .keyboardType(.decimalPad)
                            .font(.title2)
                    }
                }

                Section("Details") {
                    TextField("Description", text: $description)

                    if type == .expense {
                        Picker("Category", selection: $selectedExpenseCategory) {
                            ForEach(ExpenseCategory.allCases, id: \.self) { category in
                                HStack {
                                    Image(systemName: category.icon)
                                    Text(category.rawValue)
                                }
                                .tag(category)
                            }
                        }
                    } else {
                        Picker("Category", selection: $selectedIncomeCategory) {
                            ForEach(IncomeCategory.allCases, id: \.self) { category in
                                HStack {
                                    Image(systemName: category.icon)
                                    Text(category.rawValue)
                                }
                                .tag(category)
                            }
                        }
                    }

                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                }
            }
            .navigationTitle("Add Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveTransaction()
                    }
                    .disabled(!isValid)
                }
            }
        }
    }

    private var isValid: Bool {
        !amount.isEmpty && !description.isEmpty && Double(amount) != nil
    }

    private func saveTransaction() {
        guard let amountValue = Double(amount),
              let userId = authViewModel.currentUser?.id,
              let userName = authViewModel.currentUser?.name,
              let familyId = authViewModel.currentUser?.familyId else { return }

        let category = type == .expense ? selectedExpenseCategory.rawValue : selectedIncomeCategory.rawValue

        Task {
            let success = await viewModel.addTransaction(
                familyId: familyId,
                type: type,
                amount: amountValue,
                category: category,
                description: description,
                date: date,
                notes: notes.isEmpty ? nil : notes,
                userId: userId,
                userName: userName
            )

            if success {
                dismiss()
            }
        }
    }
}
