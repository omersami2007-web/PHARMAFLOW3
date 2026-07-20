import SwiftUI

public struct ProductListView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var searchQuery = ""
    
    @Environment(\.colorScheme) var colorScheme
    private var isDark: Bool { colorScheme == .dark }
    
    private var cardBg: Color {
        isDark ? Color.pharmaSurfaceContainerDark : Color.white
    }
    
    private var cardBorderColor: Color {
        isDark ? Color.white.opacity(0.1) : Color.pharmaOutlineVariant.opacity(0.3)
    }
    
    private var textColor: Color {
        isDark ? Color.white : Color.pharmaOnSurface
    }
    
    private var textMutedColor: Color {
        isDark ? Color.pharmaOnSurfaceVariantDark : Color.pharmaOnSurfaceVariant
    }
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ZStack {
                (isDark ? Color.pharmaBackgroundDark : Color.pharmaBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 16) {
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(textMutedColor)
                        TextField("Search catalog SKU, name...", text: $searchQuery)
                            .font(.system(size: 14))
                            .foregroundColor(textColor)
                    }
                    .padding(12)
                    .background(cardBg)
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(cardBorderColor, lineWidth: 1))
                    .padding(.horizontal)
                    .padding(.top, 12)
                    
                    if filteredProducts.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "square.grid.3x3.topleft.filled")
                                .font(.system(size: 48))
                                .foregroundColor(textMutedColor.opacity(0.6))
                            Text("No Products Catalogued")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(textColor)
                            Text("No inventory items found matching filters.")
                                .font(.system(size: 12))
                                .foregroundColor(textMutedColor)
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(filteredProducts) { prod in
                                HStack {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(prod.name)
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(textColor)
                                        
                                        HStack(spacing: 8) {
                                            Text("SKU: \(prod.sku)")
                                                .font(.system(size: 12))
                                                .foregroundColor(textMutedColor)
                                            Text("|")
                                                .font(.system(size: 12))
                                                .foregroundColor(cardBorderColor)
                                            Text("Category: \(prod.category)")
                                                .font(.system(size: 12))
                                                .foregroundColor(textMutedColor)
                                        }
                                    }
                                    Spacer()
                                    
                                    Text(String(format: "$%.2f", prod.price))
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(Color.pharmaPrimary)
                                        .cornerRadius(8)
                                }
                                .padding()
                                .background(cardBg)
                                .cornerRadius(12)
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(cardBorderColor, lineWidth: 1))
                                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                            }
                        }
                        .listStyle(PlainListStyle())
                    }
                }
            }
            .navigationTitle("Product Catalog")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private var filteredProducts: [Product] {
        if searchQuery.isEmpty {
            return viewModel.products
        }
        return viewModel.products.filter {
            $0.name.localizedCaseInsensitiveContains(searchQuery) ||
            $0.sku.localizedCaseInsensitiveContains(searchQuery)
        }
    }
}
