import UIKit

extension UIView {
    /// 테두리와 모서리 곡률 적용, 뷰마다 한 번만 호출
    func applyBorder(width: CGFloat, color: UIColor, radius: CGFloat? = nil) {
        layer.borderWidth = width
        layer.borderColor = color.resolvedColor(with: traitCollection).cgColor
        if let radius {
            layer.cornerRadius = radius
        }
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: Self, _: UITraitCollection) in
            view.layer.borderColor = color.resolvedColor(with: view.traitCollection).cgColor
        }
    }
}
