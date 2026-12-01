import XCTest
@testable import GiftListKit

final class GiftListServiceTests: XCTestCase {
    let owner = UUID()
    let alice = UUID()
    let bob = UUID()
    let stranger = UUID()

    var service: GiftListService!
    var listID: UUID!
    var lego: Item!
    var book: Item!

    override func setUp() async throws {
        service = GiftListService(now: { Date(timeIntervalSince1970: 0) })
        listID = await service.createList(ownerID: owner, title: "Birthday").id
        lego = try await service.addItem(Item(name: "Lego set", price: 49.99), to: listID, by: owner)
        book = try await service.addItem(Item(name: "Book"), to: listID, by: owner)
        try await service.subscribe(alice, to: listID)
        try await service.subscribe(bob, to: listID)
    }

    func testPurchasedItemHiddenFromAllViewers() async throws {
        try await service.purchase(itemID: lego.id, on: listID, by: alice)

        let aliceView = try await service.viewerView(of: listID, by: alice)
        let bobView = try await service.viewerView(of: listID, by: bob)
        XCTAssertEqual(aliceView.items, [book])
        XCTAssertEqual(bobView.items, [book])
    }

    func testCreatorStillSeesPurchasedItem() async throws {
        try await service.purchase(itemID: lego.id, on: listID, by: alice)

        let ownerView = try await service.creatorView(of: listID, by: owner)
        XCTAssertEqual(ownerView.items, [lego, book])
    }

    func testCannotPurchaseTwice() async throws {
        try await service.purchase(itemID: lego.id, on: listID, by: alice)
        await assertThrows(.alreadyPurchased) {
            try await self.service.purchase(itemID: self.lego.id, on: self.listID, by: self.bob)
        }
    }

    func testNonSubscriberCannotViewOrPurchase() async {
        await assertThrows(.notSubscribed) {
            _ = try await self.service.viewerView(of: self.listID, by: self.stranger)
        }
        await assertThrows(.notSubscribed) {
            try await self.service.purchase(itemID: self.lego.id, on: self.listID, by: self.stranger)
        }
    }

    func testOwnerCannotSubscribeOrPurchaseOwnList() async {
        await assertThrows(.cannotSubscribeToOwnList) {
            try await self.service.subscribe(self.owner, to: self.listID)
        }
        await assertThrows(.cannotPurchaseFromOwnList) {
            try await self.service.purchase(itemID: self.lego.id, on: self.listID, by: self.owner)
        }
    }

    func testOnlyOwnerCanEditOrSeeCreatorView() async {
        await assertThrows(.notOwner) {
            try await self.service.addItem(Item(name: "Hack"), to: self.listID, by: self.alice)
        }
        await assertThrows(.notOwner) {
            _ = try await self.service.creatorView(of: self.listID, by: self.alice)
        }
    }

    func testUnsubscribeRevokesAccess() async {
        await service.unsubscribe(alice, from: listID)
        await assertThrows(.notSubscribed) {
            _ = try await self.service.viewerView(of: self.listID, by: self.alice)
        }
    }

    func testCancelPurchaseRestoresItemForViewers() async throws {
        try await service.purchase(itemID: lego.id, on: listID, by: alice)
        await assertThrows(.itemNotFound) {
            try await self.service.cancelPurchase(itemID: self.lego.id, by: self.bob)
        }
        try await service.cancelPurchase(itemID: lego.id, by: alice)

        let bobView = try await service.viewerView(of: listID, by: bob)
        XCTAssertEqual(bobView.items, [lego, book])
    }

    func testRemovingItemClearsPurchase() async throws {
        try await service.purchase(itemID: lego.id, on: listID, by: alice)
        try await service.removeItem(lego.id, from: listID, by: owner)
        try await service.addItem(lego, to: listID, by: owner)

        let bobView = try await service.viewerView(of: listID, by: bob)
        XCTAssertEqual(Set(bobView.items), [lego, book])
    }

    func testPurchaseRecord() async throws {
        let purchase = try await service.purchase(itemID: book.id, on: listID, by: bob)
        XCTAssertEqual(purchase.itemID, book.id)
        XCTAssertEqual(purchase.purchaserID, bob)
        XCTAssertEqual(purchase.purchasedAt, Date(timeIntervalSince1970: 0))
    }

    func testUnknownListAndItem() async {
        await assertThrows(.listNotFound) {
            _ = try await self.service.viewerView(of: UUID(), by: self.alice)
        }
        await assertThrows(.itemNotFound) {
            try await self.service.purchase(itemID: UUID(), on: self.listID, by: self.alice)
        }
    }

    private func assertThrows(
        _ expected: GiftListError,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ body: () async throws -> Void
    ) async {
        do {
            try await body()
            XCTFail("Expected \(expected), nothing thrown", file: file, line: line)
        } catch let error as GiftListError {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("Unexpected error \(error)", file: file, line: line)
        }
    }
}
