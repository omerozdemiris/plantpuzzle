import Foundation
import StoreKit

@MainActor
final class StoreKitManager: ObservableObject {
    static let productIDs = [
        "com.omerozdemir.batonela.pack.wildflowers",
        "com.omerozdemir.batonela.pack.tropical"
    ]

    @Published private(set) var productsByID: [String: Product] = [:]
    @Published private(set) var purchasedProductIDs: Set<String> = []
    @Published private(set) var isPurchasing = false
    @Published var errorMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = listenForTransactionUpdates()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: Self.productIDs)
            var map: [String: Product] = [:]
            for product in products {
                map[product.id] = product
            }
            productsByID = map
        } catch {
            // Silently fallback to localized display price if offline
        }
    }

    func refreshEntitlements() async {
        var unlocked: Set<String> = []
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.revocationDate == nil {
                unlocked.insert(transaction.productID)
            }
        }
        purchasedProductIDs = unlocked
    }

    func purchase(productID: String) async {
        guard let product = productsByID[productID] else {
            await loadProducts()
            guard let retried = productsByID[productID] else { return }
            await executePurchase(retried)
            return
        }
        await executePurchase(product)
    }

    private func executePurchase(_ product: Product) async {
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    purchasedProductIDs.insert(transaction.productID)
                    await transaction.finish()
                }
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restorePurchases() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    func displayPrice(for productID: String, language: AppLanguage) -> String {
        if let product = productsByID[productID] {
            return product.displayPrice
        }
        return language == .tr ? "100 TL" : "$9.99"
    }

    private func listenForTransactionUpdates() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await self?.handleVerifiedTransaction(transaction)
                    await transaction.finish()
                }
            }
        }
    }

    private func handleVerifiedTransaction(_ transaction: Transaction) {
        if transaction.revocationDate == nil {
            purchasedProductIDs.insert(transaction.productID)
        } else {
            purchasedProductIDs.remove(transaction.productID)
        }
    }
}
