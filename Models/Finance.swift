//
//  Finance.swift
//  SilvaHub
//
//  Finance tracking models
//

import Foundation
import FirebaseFirestore

enum TransactionType: String, Codable {
    case income = "Income"
    case expense = "Expense"
}

enum ExpenseCategory: String, Codable, CaseIterable {
    case groceries = "Groceries"
    case utilities = "Utilities"
    case rent = "Rent/Mortgage"
    case transportation = "Transportation"
    case healthcare = "Healthcare"
    case education = "Education"
    case entertainment = "Entertainment"
    case dining = "Dining Out"
    case shopping = "Shopping"
    case childcare = "Childcare"
    case insurance = "Insurance"
    case debt = "Debt Payment"
    case savings = "Savings"
    case other = "Other"

    var icon: String {
        switch self {
        case .groceries: return "cart.fill"
        case .utilities: return "bolt.fill"
        case .rent: return "house.fill"
        case .transportation: return "car.fill"
        case .healthcare: return "cross.fill"
        case .education: return "book.fill"
        case .entertainment: return "tv.fill"
        case .dining: return "fork.knife"
        case .shopping: return "bag.fill"
        case .childcare: return "figure.and.child.holdinghands"
        case .insurance: return "shield.fill"
        case .debt: return "creditcard.fill"
        case .savings: return "banknote.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

enum IncomeCategory: String, Codable, CaseIterable {
    case salary = "Salary"
    case freelance = "Freelance"
    case business = "Business"
    case investment = "Investment"
    case gift = "Gift"
    case refund = "Refund"
    case other = "Other"

    var icon: String {
        switch self {
        case .salary: return "dollarsign.circle.fill"
        case .freelance: return "briefcase.fill"
        case .business: return "building.2.fill"
        case .investment: return "chart.line.uptrend.xyaxis"
        case .gift: return "gift.fill"
        case .refund: return "arrow.uturn.backward.circle.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

struct Transaction: Identifiable, Codable {
    @DocumentID var id: String?
    var familyId: String
    var type: TransactionType
    var amount: Double
    var category: String // ExpenseCategory or IncomeCategory as string
    var description: String
    var date: Date
    var createdBy: String // User ID
    var createdByName: String
    var notes: String?
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case familyId
        case type
        case amount
        case category
        case description
        case date
        case createdBy
        case createdByName
        case notes
        case createdAt
    }
}

struct Budget: Identifiable, Codable {
    @DocumentID var id: String?
    var familyId: String
    var category: String // ExpenseCategory as string
    var monthlyLimit: Double
    var month: Int // 1-12
    var year: Int
    var createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case familyId
        case category
        case monthlyLimit
        case month
        case year
        case createdAt
    }
}

struct MonthlyFinanceSummary {
    var month: Int
    var year: Int
    var totalIncome: Double
    var totalExpense: Double
    var balance: Double
    var expensesByCategory: [String: Double]
    var incomeByCategory: [String: Double]
}
