//
//  FirebaseService.swift
//  SilvaHub
//
//  Firebase database service
//

import Foundation
import FirebaseFirestore
import FirebaseAuth

class FirebaseService {
    static let shared = FirebaseService()
    private let db = Firestore.firestore()

    private init() {
        // Log successful Firestore initialization
        print("✅ Firestore service initialized")
    }

    // MARK: - User Operations
    func createUser(_ user: User) async throws {
        guard let userId = user.id else { return }
        try db.collection("users").document(userId).setData(from: user)
    }

    func getUser(userId: String) async throws -> User? {
        let document = try await db.collection("users").document(userId).getDocument()
        return try document.data(as: User.self)
    }

    func updateUser(_ user: User) async throws {
        guard let userId = user.id else { return }
        try db.collection("users").document(userId).setData(from: user)
    }

    // MARK: - Family Operations
    func createFamily(_ family: Family) async throws -> String {
        let docRef = try db.collection("families").addDocument(from: family)
        return docRef.documentID
    }

    func getFamily(familyId: String) async throws -> Family? {
        let document = try await db.collection("families").document(familyId).getDocument()
        return try document.data(as: Family.self)
    }

    func updateFamily(_ family: Family) async throws {
        guard let familyId = family.id else { return }
        try db.collection("families").document(familyId).setData(from: family)
    }

    func getFamilyMembers(familyId: String) async throws -> [FamilyMember] {
        let family = try await getFamily(familyId: familyId)
        guard let memberIds = family?.memberIds else { return [] }

        var members: [FamilyMember] = []
        for memberId in memberIds {
            if let user = try await getUser(userId: memberId) {
                let member = FamilyMember(
                    id: user.id ?? memberId,
                    name: user.name,
                    email: user.email,
                    profileColor: user.profileColor
                )
                members.append(member)
            }
        }
        return members
    }

    func joinFamilyByCode(userId: String, inviteCode: String) async throws -> String? {
        let snapshot = try await db.collection("families")
            .whereField("inviteCode", isEqualTo: inviteCode)
            .getDocuments()

        guard let familyDoc = snapshot.documents.first else {
            return nil
        }

        var family = try familyDoc.data(as: Family.self)

        if !family.memberIds.contains(userId) {
            family.memberIds.append(userId)
            try await updateFamily(family)
        }

        return family.id
    }

    // MARK: - Event Operations
    func createEvent(_ event: CalendarEvent) async throws -> String {
        let docRef = try db.collection("events").addDocument(from: event)
        return docRef.documentID
    }

    func updateEvent(_ event: CalendarEvent) async throws {
        guard let eventId = event.id else { return }
        try db.collection("events").document(eventId).setData(from: event)
    }

    func deleteEvent(eventId: String) async throws {
        try await db.collection("events").document(eventId).delete()
    }

    func getEvents(familyId: String, startDate: Date, endDate: Date) async throws -> [CalendarEvent] {
        let snapshot = try await db.collection("events")
            .whereField("familyId", isEqualTo: familyId)
            .whereField("startDate", isGreaterThanOrEqualTo: startDate)
            .whereField("startDate", isLessThanOrEqualTo: endDate)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: CalendarEvent.self) }
    }

    func observeEvents(familyId: String, currentUserId: String, completion: @escaping ([CalendarEvent]) -> Void) -> ListenerRegistration {
        return db.collection("events")
            .whereField("familyId", isEqualTo: familyId)
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents else { return }
                let allEvents = documents.compactMap { try? $0.data(as: CalendarEvent.self) }

                // Filter events: show local events to all family members,
                // but Google Calendar events only to the user who owns them
                let filteredEvents = allEvents.filter { event in
                    if event.syncSource == .googleCalendar {
                        return event.createdBy == currentUserId
                    }
                    return true // Local events visible to all family members
                }

                completion(filteredEvents)
            }
    }

    // MARK: - Event Comments
    func addEventComment(_ comment: EventComment) async throws {
        try db.collection("eventComments").addDocument(from: comment)
    }

    func getEventComments(eventId: String) async throws -> [EventComment] {
        let snapshot = try await db.collection("eventComments")
            .whereField("eventId", isEqualTo: eventId)
            .order(by: "createdAt", descending: false)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: EventComment.self) }
    }

    // MARK: - Transaction Operations
    func createTransaction(_ transaction: Transaction) async throws -> String {
        let docRef = try db.collection("transactions").addDocument(from: transaction)
        return docRef.documentID
    }

    func updateTransaction(_ transaction: Transaction) async throws {
        guard let transactionId = transaction.id else { return }
        try db.collection("transactions").document(transactionId).setData(from: transaction)
    }

    func deleteTransaction(transactionId: String) async throws {
        try await db.collection("transactions").document(transactionId).delete()
    }

    func getTransactions(familyId: String, month: Int, year: Int) async throws -> [Transaction] {
        let calendar = Calendar.current
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1

        guard let startDate = calendar.date(from: components),
              let endDate = calendar.date(byAdding: DateComponents(month: 1, day: -1), to: startDate) else {
            return []
        }

        let snapshot = try await db.collection("transactions")
            .whereField("familyId", isEqualTo: familyId)
            .whereField("date", isGreaterThanOrEqualTo: startDate)
            .whereField("date", isLessThanOrEqualTo: endDate)
            .order(by: "date", descending: true)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: Transaction.self) }
    }

    func observeTransactions(familyId: String, completion: @escaping ([Transaction]) -> Void) -> ListenerRegistration {
        return db.collection("transactions")
            .whereField("familyId", isEqualTo: familyId)
            .order(by: "date", descending: true)
            .addSnapshotListener { snapshot, error in
                guard error == nil, let documents = snapshot?.documents else {
                    return
                }
                let transactions = documents.compactMap { try? $0.data(as: Transaction.self) }
                completion(transactions)
            }
    }

    // MARK: - Budget Operations
    func createBudget(_ budget: Budget) async throws -> String {
        let docRef = try db.collection("budgets").addDocument(from: budget)
        return docRef.documentID
    }

    func updateBudget(_ budget: Budget) async throws {
        guard let budgetId = budget.id else {
            return
        }
        try db.collection("budgets").document(budgetId).setData(from: budget)
    }

    func getBudgets(familyId: String, month: Int, year: Int) async throws -> [Budget] {
        let snapshot = try await db.collection("budgets")
            .whereField("familyId", isEqualTo: familyId)
            .whereField("month", isEqualTo: month)
            .whereField("year", isEqualTo: year)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: Budget.self) }
    }

    // MARK: - Note Operations
    func createNote(_ note: Note) async throws -> String {
        let docRef = try db.collection("notes").addDocument(from: note)
        return docRef.documentID
    }

    func updateNote(_ note: Note) async throws {
        guard let noteId = note.id else { return }
        try db.collection("notes").document(noteId).setData(from: note)
    }

    func deleteNote(noteId: String) async throws {
        try await db.collection("notes").document(noteId).delete()
    }

    func getNotes(familyId: String, includeArchived: Bool = false) async throws -> [Note] {
        var query: Query = db.collection("notes")
            .whereField("familyId", isEqualTo: familyId)

        if !includeArchived {
            query = query.whereField("isArchived", isEqualTo: false)
        }

        let snapshot = try await query
            .order(by: "updatedAt", descending: true)
            .getDocuments()

        return snapshot.documents.compactMap { try? $0.data(as: Note.self) }
    }

    func observeNotes(familyId: String, completion: @escaping ([Note]) -> Void) -> ListenerRegistration {
        return db.collection("notes")
            .whereField("familyId", isEqualTo: familyId)
            .whereField("isArchived", isEqualTo: false)
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents else { return }
                let notes = documents.compactMap { try? $0.data(as: Note.self) }
                completion(notes)
            }
    }
}
