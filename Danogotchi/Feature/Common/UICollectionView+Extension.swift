import UIKit

extension UICollectionView {
    func setView(title: String) {
        let titleLabel: UILabel = {
            let label = UILabel()
            label.text = title
            label.textAlignment = .center
            label.textColor = UIKitAppColor.textPrimary
            label.font = UIKitAppFont.footnote
            label.numberOfLines = 0
            return label
        }()
        backgroundView = titleLabel
    }
    
    func restore() {
        backgroundView = nil
    }
}
