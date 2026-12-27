#if os(iOS)
  import SwiftUI

  struct NativeDeck: UIViewRepresentable {
    let items: [Flight]
    let index: Int
    let reduce: Bool
    let choose, open: (Flight) -> Void
    func makeUIView(context: Context) -> FlightScroller { FlightScroller() }
    func updateUIView(_ view: FlightScroller, context: Context) { view.configure(self) }
  }

  // The scroll view owns inertia. Only settling a card updates the globe.
  final class FlightScroller: UIScrollView, UIScrollViewDelegate {
    private var model: NativeDeck?
    private var previousSize: CGSize = .zero
    private var cells: [Int: UIButton] = [:]
    private var pending = false
    private var suppress = false

    private var strideLength: CGFloat {
      max(1, bounds.width)
    }
    private var offset: CGFloat { contentOffset.x }
    private func point(_ index: Int) -> CGPoint {
      let x = CGFloat(index) * strideLength
      return CGPoint(x: x, y: 0)
    }
    init() {
      super.init(frame: .zero)
      delegate = self
      showsHorizontalScrollIndicator = false
      showsVerticalScrollIndicator = false
      contentInsetAdjustmentBehavior = .never
      scrollsToTop = false
      decelerationRate = .fast
      clipsToBounds = true
      delaysContentTouches = true
    }
    required init?(coder: NSCoder) { nil }
    override func touchesShouldCancel(in view: UIView) -> Bool { true }
    func configure(_ next: NativeDeck) {
      let old = model
      let rebuild =
        old?.items.count != next.items.count || old?.items != next.items
      model = next
      if rebuild {
        pending = true
        layer.cornerRadius = 0
        layer.cornerCurve = .continuous
        bounces = true
        isPagingEnabled = true
        alwaysBounceVertical = false
        alwaysBounceHorizontal = next.items.count > 1
        setNeedsLayout()
      } else if next.index != old?.index {
        let dest = point(next.index)
        if abs(offset - CGFloat(next.index) * strideLength) > 0.5 {
          setContentOffset(dest, animated: !next.reduce && abs(next.index - (old?.index ?? 0)) <= 3)
        }
        setNeedsLayout()
      }
    }
    override func layoutSubviews() {
      super.layoutSubviews()
      guard let m = model, bounds.width > 0, bounds.height > 0, !m.items.isEmpty, !suppress else {
        return
      }
      if previousSize != bounds.size || pending {
        suppress = true
        previousSize = bounds.size
        pending = false
        for view in cells.values { view.removeFromSuperview() }
        cells.removeAll()
        let extent = CGFloat(m.items.count - 1) * strideLength
        contentSize = CGSize(
          width: bounds.width + extent,
          height: bounds.height)
        setContentOffset(point(m.index), animated: false)
        suppress = false
      }
      place(m)
    }
    private func place(_ m: NativeDeck) {
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      defer { CATransaction.commit() }
      let n = m.items.count
      let position = min(CGFloat(n - 1), max(0, offset / strideLength))
      let current = Self.snap(position, n)
      let range = max(0, current - 2)..<min(n, current + 3)
      for i in cells.keys.filter({ !range.contains($0) }) {
        cells.removeValue(forKey: i)?.removeFromSuperview()
      }
      // Hosts have fixed bounds. Reveal only the visible area, never animate insertion or opacity.
      for i in range {
        let cell: UIButton
        if let existing = cells[i] {
          cell = existing
        } else {
          let f = m.items[i]
          cell = UIButton(type: .custom)
          cell.clipsToBounds = true
          cell.layer.zPosition = CGFloat(i)
          cell.isAccessibilityElement = true
          cell.accessibilityLabel =
            "\(f.airline) \(f.number)，\(f.from.airportName)至\(f.to.airportName)，\(f.day)"
          cell.addAction(UIAction { [weak self] _ in self?.model?.open(f) }, for: .touchUpInside)
          let card = UIHostingConfiguration {
            DisplayPass(f: f).padding(.horizontal, 2)
          }.margins(.all, 0).makeContentView()
          card.autoresizingMask = []
          card.backgroundColor = .clear
          card.isUserInteractionEnabled = false
          cell.addSubview(card)
          card.frame = CGRect(
            x: 0, y: 0, width: bounds.width, height: bounds.height)
          if let next = cells[i + 1] {
            insertSubview(cell, belowSubview: next)
          } else {
            addSubview(cell)
          }
          cells[i] = cell
        }
        cell.accessibilityTraits = i == m.index ? [.button, .selected] : .button
        cell.frame = CGRect(
          x: CGFloat(i) * strideLength, y: 0, width: bounds.width, height: bounds.height)
      }
    }
    private static func snap(_ value: CGFloat, _ count: Int) -> Int {
      max(0, min(count - 1, Int(value.rounded())))
    }
    override func accessibilityScroll(_ direction: UIAccessibilityScrollDirection) -> Bool {
      guard let m = model else { return false }
      let delta: Int
      switch direction {
      case .up, .left, .next: delta = 1
      case .down, .right, .previous: delta = -1
      default: return false
      }
      guard m.items.indices.contains(m.index + delta) else { return false }
      let f = m.items[m.index + delta]
      m.choose(f)
      UIAccessibility.post(
        notification: .pageScrolled,
        argument: f.number + " " + f.from.airportName + " 至 " + f.to.airportName)
      return true
    }
    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) { settle() }
    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
      if !decelerate { settle() }
    }
    private func settle() {
      guard let m = model, !m.items.isEmpty, !pending else { return }
      let index = Self.snap(offset / strideLength, m.items.count)
      if abs(offset - CGFloat(index) * strideLength) > 0.5 {
        setContentOffset(point(index), animated: !m.reduce)
      }
      if index != m.index { m.choose(m.items[index]) }
    }
  }
#endif
