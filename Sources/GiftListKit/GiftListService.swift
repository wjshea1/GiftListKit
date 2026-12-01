import Foundation

public enum GiftListError: Error, Equatable, Sendable {
    case listNotFound
    case itemNotFound
    case notOwner
    case notSubscribed
    case cannotSubscribeToOwnList
    case cannotPurchaseFromOwnList
    case alreadyPurchased
}

/// What a caller is allowed to see of a list. Owners and viewers get different projections,
/// so the purchase state can't leak to the owner by accident.
public struct ListView: Equatable, Sendable {
    public let listID: UUID
    public let title: String
    public let items: [Item]
}

/// Enforces the gifting rules. Intended to run server-side; clients only receive `ListView`s.
///
/// - The owner always sees every item, purchased or not, and never learns about purchases.
/// - Subscribers see only items nobody has bought yet.
/// - An item can be bought once, only by a subscriber, never by the owner.
public actor GiftListService {
    private var lists: [UUID: WishList] = [:]
    private var subscriptions: Set<Subscription> = []
    private var purchases: [UUID: Purchase] = [:] // keyed by itemID
    private let now: @Sendable () -> Date

    public init(now: @escaping @Sendable () -> Date = { Date() }) {
        self.now = now
    }

    // MARK: Owner

    @discardableResult
    public func createList(ownerID: UserID, title: String) -> WishList {
        let list = WishList(ownerID: ownerID, title: title)
        lists[list.id] = list
        return list
    }

    @discardableResult
    public func addItem(_ item: Item, to listID: UUID, by userID: UserID) throws -> Item {
        var list = try ownedList(listID, by: userID)
        list.items.append(item)
        lists[listID] = list
        return item
    }

    /// Removing an item also drops any purchase of it.
    public func removeItem(_ itemID: UUID, from listID: UUID, by userID: UserID) throws {
        var list = try ownedList(listID, by: userID)
        guard list.items.contains(where: { $0.id == itemID }) else { throw GiftListError.itemNotFound }
        list.items.removeAll { $0.id == itemID }
        lists[listID] = list
        purchases[itemID] = nil
    }

    /// The creator's view: every item, with no purchase information.
    public func creatorView(of listID: UUID, by userID: UserID) throws -> ListView {
        let list = try ownedList(listID, by: userID)
        return ListView(listID: list.id, title: list.title, items: list.items)
    }

    // MARK: Subscriber

    public func subscribe(_ userID: UserID, to listID: UUID) throws {
        let list = try list(listID)
        guard list.ownerID != userID else { throw GiftListError.cannotSubscribeToOwnList }
        subscriptions.insert(Subscription(subscriberID: userID, listID: listID))
    }

    public func unsubscribe(_ userID: UserID, from listID: UUID) {
        subscriptions.remove(Subscription(subscriberID: userID, listID: listID))
    }

    /// The subscriber's view: only items that no one has purchased.
    public func viewerView(of listID: UUID, by userID: UserID) throws -> ListView {
        let list = try subscribedList(listID, by: userID)
        let available = list.items.filter { purchases[$0.id] == nil }
        return ListView(listID: list.id, title: list.title, items: available)
    }

    @discardableResult
    public func purchase(itemID: UUID, on listID: UUID, by userID: UserID) throws -> Purchase {
        let list = try subscribedList(listID, by: userID)
        guard list.items.contains(where: { $0.id == itemID }) else { throw GiftListError.itemNotFound }
        guard purchases[itemID] == nil else { throw GiftListError.alreadyPurchased }
        let purchase = Purchase(listID: listID, itemID: itemID, purchaserID: userID, purchasedAt: now())
        purchases[itemID] = purchase
        return purchase
    }

    /// Lets the buyer undo their own purchase (e.g. order cancelled).
    public func cancelPurchase(itemID: UUID, by userID: UserID) throws {
        guard let existing = purchases[itemID], existing.purchaserID == userID else {
            throw GiftListError.itemNotFound
        }
        purchases[itemID] = nil
    }

    // MARK: Access checks

    private func list(_ id: UUID) throws -> WishList {
        guard let list = lists[id] else { throw GiftListError.listNotFound }
        return list
    }

    private func ownedList(_ id: UUID, by userID: UserID) throws -> WishList {
        let list = try list(id)
        guard list.ownerID == userID else { throw GiftListError.notOwner }
        return list
    }

    private func subscribedList(_ id: UUID, by userID: UserID) throws -> WishList {
        let list = try list(id)
        if list.ownerID == userID { throw GiftListError.cannotPurchaseFromOwnList }
        guard subscriptions.contains(Subscription(subscriberID: userID, listID: id)) else {
            throw GiftListError.notSubscribed
        }
        return list
    }
}
