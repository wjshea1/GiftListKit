import Foundation

public typealias UserID = UUID

/// A gift list owned by one user.
public struct WishList: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let ownerID: UserID
    public var title: String
    public var items: [Item]

    public init(id: UUID = UUID(), ownerID: UserID, title: String, items: [Item] = []) {
        self.id = id
        self.ownerID = ownerID
        self.title = title
        self.items = items
    }
}

/// Something the list owner wants.
public struct Item: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var url: URL?
    public var price: Decimal?
    public var notes: String?

    public init(id: UUID = UUID(), name: String, url: URL? = nil, price: Decimal? = nil, notes: String? = nil) {
        self.id = id
        self.name = name
        self.url = url
        self.price = price
        self.notes = notes
    }
}

/// A user following someone else's list, which lets them view and buy from it.
public struct Subscription: Hashable, Codable, Sendable {
    public let subscriberID: UserID
    public let listID: UUID

    public init(subscriberID: UserID, listID: UUID) {
        self.subscriberID = subscriberID
        self.listID = listID
    }
}

/// A record that a subscriber bought an item. Never exposed to the list owner.
public struct Purchase: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let listID: UUID
    public let itemID: UUID
    public let purchaserID: UserID
    public let purchasedAt: Date

    public init(id: UUID = UUID(), listID: UUID, itemID: UUID, purchaserID: UserID, purchasedAt: Date = Date()) {
        self.id = id
        self.listID = listID
        self.itemID = itemID
        self.purchaserID = purchaserID
        self.purchasedAt = purchasedAt
    }
}
