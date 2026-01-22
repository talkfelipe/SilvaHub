//
//  FinanceViewModel.swift
//  SilvaHub
//
//  Finance view model
//

import Foundation
import FirebaseFirestore
import Combine

@MainActor
class FinanceViewModel: ObservableObject {
    @Published var transactions: [Transaction] = []
    @Published var budgets: [Budget] = []
    @Published var selectedMonth = Date()
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let firebaseService = FirebaseService.shared
    private var transactionsListener: ListenerRegistration?

    var monthlySummary: MonthlyFinanceSummary {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: selectedMonth)
        let year = calendar.component(.year, from: selectedMonth)

        let monthTransactions = transactions.filter { transaction in
            let transMonth = calendar.component(.month, from: transaction.date)
            let transYear = calendar.component(.year, from: transaction.date)
            return transMonth == month && transYear == year
        }

        var totalIncome: Double = 0
        var totalExpense: Double = 0
        var expensesByCategory: [String: Double] = [:]
        var incomeByCategory: [String: Double] = [:]

        for transaction in monthTransactions {
            if transaction.type == .income {
                totalIncome += transaction.amount
                incomeByCategory[transaction.category, default: 0] += transaction.amount
            } else {
                totalExpense += transaction.amount
                expensesByCategory[transaction.category, default: 0] += transaction.amount
            }
        }

        return MonthlyFinanceSummary(
            month: month,
            year: year,
            totalIncome: totalIncome,
            totalExpense: totalExpense,
            balance: totalIncome - totalExpense,
            expensesByCategory: expensesByCategory,
            incomeByCategory: incomeByCategory
        )
    }

    func observeTransactions(familyId: String) {
        transactionsListener?.remove()
        transactionsListener = firebaseService.observeTransactions(familyId: familyId) { [weak self] transactions in
            self?.transactions = transactions
        }
    }

    func loadMonthData(familyId: String) async {
        isLoading = true
        let calendar = Calendar.current
        let month = calendar.component(.month, from: selectedMonth)
        let year = calendar.component(.year, from: selectedMonth)

        do {
            // Only load budgets for the month, transactions come from real-time listener
            budgets = try await firebaseService.getBudgets(familyId: familyId, month: month, year: year)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func addTransaction(
        familyId: String,
        type: TransactionType,
        amount: Double,
        category: String,
        description: String,
        date: Date,
        notes: String?,
        userId: String,
        userName: String
    ) async -> Bool {
        let transaction = Transaction(
            familyId: familyId,
            type: type,
            amount: amount,
            category: category,
            description: description,
            date: date,
            createdBy: userId,
            createdByName: userName,
            notes: notes,
            createdAt: Date()
        )

        do {
            _ = try await firebaseService.createTransaction(transaction)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func updateTransaction(_ transaction: Transaction) async -> Bool {
        do {
            try await firebaseService.updateTransaction(transaction)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func deleteTransaction(transactionId: String) async -> Bool {
        do {
            try await firebaseService.deleteTransaction(transactionId: transactionId)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func setBudget(familyId: String, category: String, amount: Double) async -> Bool {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: selectedMonth)
        let year = calendar.component(.year, from: selectedMonth)

        if let existingBudget = budgets.first(where: { $0.category == category }) {
            var updated = existingBudget
            updated.monthlyLimit = amount
            do {
                try await firebaseService.updateBudget(updated)
                await loadMonthData(familyId: familyId)
                return true
            } catch {
                errorMessage = error.localizedDescription
                return false
            }
        } else {
            let budget = Budget(
                familyId: familyId,
                category: category,
                monthlyLimit: amount,
                month: month,
                year: year,
                createdAt: Date()
            )

            do {
                _ = try await firebaseService.createBudget(budget)
                await loadMonthData(familyId: familyId)
                return true
            } catch {
                errorMessage = error.localizedDescription
                return false
            }
        }
    }

    func getBudgetForCategory(_ category: String) -> Budget? {
        budgets.first { $0.category == category }
    }

    func getSpentForCategory(_ category: String) -> Double {
        monthlySummary.expensesByCategory[category] ?? 0
    }

    deinit {
        transactionsListener?.remove()
    }
}
