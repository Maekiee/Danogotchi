import RxCocoa
import RxSwift
import SnapKit
import UIKit

final class UIKitCustomProgressView: UIView {
    private let trackView: UIView = {
        let view = UIView()
        view.backgroundColor = UIKitAppColor.surface
        view.applyBorder(width: AppBorder.thin, color: UIKitAppColor.outline)
        return view
    }()

    private let progressFillView = UIView()
    
    private var progressWidthConstraint: Constraint?
    private var currentProgress: Float = 0.0

    /// 채움 색은 호출부에서 지정
    init(fillColor: UIColor = UIKitAppColor.inverse) {
        super.init(frame: .zero)
        progressFillView.backgroundColor = fillColor
        setupLayout()
    }
    
    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func setupLayout() {
        backgroundColor = .clear
        
        addSubview(trackView)
        trackView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        trackView.addSubview(progressFillView)
        progressFillView.snp.makeConstraints { make in
            make.top.bottom.leading.equalToSuperview()
            self.progressWidthConstraint = make.width.equalTo(0).constraint
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        let cornerRadius = bounds.height / 2
        
        trackView.layer.cornerRadius = cornerRadius
        progressFillView.layer.cornerRadius = cornerRadius

        trackView.clipsToBounds = true

        progressWidthConstraint?.update(offset: trackView.bounds.width * CGFloat(currentProgress))
    }

    func setProgress(_ progress: Float, animated: Bool) {
        currentProgress = max(0.0, min(1.0, progress))

        let newWidth = trackView.bounds.width * CGFloat(currentProgress)

        progressWidthConstraint?.update(offset: newWidth)
        
        if animated {
            UIView.animate(withDuration: 0.25) {
                self.trackView.layoutIfNeeded()
            }
        } else {
            trackView.layoutIfNeeded()
        }
    }
}

extension Reactive where Base: UIKitCustomProgressView {
    var progress: Binder<Float> {
        Binder(base) { view, progress in
            view.setProgress(progress, animated: true)
        }
    }
}
