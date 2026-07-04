//
//  LiveSearchBarViewController.swift
//
//  CotEditor
//  https://coteditor.com
//
//  Created by Codex on 2026-04-14.
//
//  ---------------------------------------------------------------------------
//
//  © 2026 1024jp
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  https://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import AppKit
import TextFind

@MainActor final class LiveSearchBarViewController: NSViewController, NSSearchFieldDelegate {
    
    // MARK: Private Properties
    
    private let state: FindBarState
    private let settings: TextFinderSettings = .shared
    private let dismissHandler: () -> Void
    
    private let searchField = NSSearchField()
    private let resultField = NSTextField(labelWithString: "")
    private let previousButton = NSButton()
    private let nextButton = NSButton()
    private let closeButton = NSButton()
    
    private var result: FindResult?
    private var resultClientIdentifier: ObjectIdentifier?
    
    private var findObservationTask: Task<Void, Never>?
    private var selectionObservationTask: Task<Void, Never>?
    private var mainWindowObservationTask: Task<Void, Never>?
    
    
    // MARK: Lifecycle
    
    init(state: FindBarState, dismissHandler: @escaping () -> Void) {
        
        self.state = state
        self.dismissHandler = dismissHandler
        
        super.init(nibName: nil, bundle: nil)
    }
    
    
    required init?(coder: NSCoder) {
        
        fatalError("init(coder:) has not been implemented")
    }
    
    
    isolated deinit {
        self.findObservationTask?.cancel()
        self.selectionObservationTask?.cancel()
        self.mainWindowObservationTask?.cancel()
    }
    
    
    override func loadView() {
        
        let effectView = NSVisualEffectView()
        effectView.material = .headerView
        effectView.blendingMode = .withinWindow
        effectView.state = .active
        
        let stackView = NSStackView()
        stackView.orientation = .horizontal
        stackView.alignment = .centerY
        stackView.spacing = 8
        stackView.translatesAutoresizingMaskIntoConstraints = false
        
        self.searchField.controlSize = .small
        self.searchField.placeholderString = String(localized: "Live Search",
                                                    defaultValue: "Live Search", table: "MainMenu")
        self.searchField.sendsWholeSearchString = true
        self.searchField.target = self
        self.searchField.action = #selector(self.submitSearch(_:))
        self.searchField.delegate = self
        
        self.previousButton.image = NSImage(systemSymbolName: "chevron.up", accessibilityDescription: nil)
        self.previousButton.setAccessibilityLabel(String(localized: "Find Previous", table: "TextFind", comment: "button label"))
        self.previousButton.bezelStyle = .texturedRounded
        self.previousButton.controlSize = .small
        self.previousButton.target = self
        self.previousButton.action = #selector(self.findPrevious(_:))
        
        self.nextButton.image = NSImage(systemSymbolName: "chevron.down", accessibilityDescription: nil)
        self.nextButton.setAccessibilityLabel(String(localized: "Find Next", table: "TextFind", comment: "button label"))
        self.nextButton.bezelStyle = .texturedRounded
        self.nextButton.controlSize = .small
        self.nextButton.target = self
        self.nextButton.action = #selector(self.findNext(_:))
        
        self.resultField.font = .monospacedDigitSystemFont(ofSize: NSFont.smallSystemFontSize, weight: .regular)
        self.resultField.lineBreakMode = .byTruncatingTail
        self.resultField.textColor = .secondaryLabelColor
        self.resultField.alignment = .right
        self.resultField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        self.closeButton.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: nil)
        self.closeButton.setAccessibilityLabel(String(localized: "Close", table: "TextFind", comment: "button label"))
        self.closeButton.isBordered = false
        self.closeButton.contentTintColor = .secondaryLabelColor
        self.closeButton.target = self
        self.closeButton.action = #selector(self.close(_:))
        
        stackView.addArrangedSubview(self.searchField)
        stackView.addArrangedSubview(self.previousButton)
        stackView.addArrangedSubview(self.nextButton)
        stackView.addArrangedSubview(self.resultField)
        stackView.addArrangedSubview(NSView())
        stackView.addArrangedSubview(self.closeButton)
        
        stackView.setCustomSpacing(12, after: self.searchField)
        
        effectView.addSubview(stackView)
        
        let separator = NSBox()
        separator.boxType = .separator
        separator.translatesAutoresizingMaskIntoConstraints = false
        effectView.addSubview(separator)
        
        NSLayoutConstraint.activate([
            self.searchField.widthAnchor.constraint(greaterThanOrEqualToConstant: 220),
            self.resultField.widthAnchor.constraint(greaterThanOrEqualToConstant: 52),
            stackView.leadingAnchor.constraint(equalTo: effectView.leadingAnchor, constant: 12),
            stackView.trailingAnchor.constraint(equalTo: effectView.trailingAnchor, constant: -8),
            stackView.topAnchor.constraint(equalTo: effectView.topAnchor, constant: 7),
            stackView.bottomAnchor.constraint(equalTo: effectView.bottomAnchor, constant: -7),
            separator.leadingAnchor.constraint(equalTo: effectView.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: effectView.trailingAnchor),
            separator.bottomAnchor.constraint(equalTo: effectView.bottomAnchor),
        ])
        
        self.view = effectView
    }
    
    
    override func viewDidLoad() {
        
        super.viewDidLoad()
        
        self.findObservationTask = Task {
            for await notification in NotificationCenter.default.notifications(named: TextFinder.DidFindMessage.name) {
                guard
                    let result = notification.userInfo?["result"] as? FindResult,
                    let clientIdentifier = notification.userInfo?["clientIdentifier"] as? ObjectIdentifier
                else { continue }
                
                self.result = result
                self.resultClientIdentifier = clientIdentifier
                self.updateResultField()
            }
        }
        
        self.selectionObservationTask = Task {
            for await notification in NotificationCenter.default.notifications(named: NSTextView.didChangeSelectionNotification) {
                guard
                    var result = self.result,
                    result.action == .find,
                    result.currentMatchIndex != nil,
                    let matchedRange = result.matchedRange,
                    let textView = notification.object as? NSTextView,
                    self.resultClientIdentifier == ObjectIdentifier(textView),
                    textView.selectedRanges.count == 1,
                    textView.selectedRange() != matchedRange
                else { continue }
                
                result.currentMatchIndex = nil
                result.matchedRange = nil
                self.result = result
                self.updateResultField()
            }
        }
        
        self.mainWindowObservationTask = Task {
            for await _ in NotificationCenter.default.notifications(named: NSWindow.didResignMainNotification) {
                self.clearResult()
            }
        }
        
        self.syncFromSharedSettings()
        self.updateButtons()
        self.updateResultField()
    }
    
    
    // MARK: Public Methods
    
    func prepare(for mode: FindBarMode) {
        
        self.state.present(mode)
        self.syncFromSharedSettings()
        self.updateButtons()
        self.focusSearchField()
    }
    
    
    func focusSearchField() {
        
        self.view.window?.makeFirstResponderDiscardingMarkedText(self.searchField)
        self.searchField.selectText(nil)
    }
    
    
    // MARK: NSSearchFieldDelegate
    
    func controlTextDidChange(_ notification: Notification) {
        
        guard let searchField = notification.object as? NSSearchField else { return }
        
        self.settings.findString = searchField.stringValue
        self.clearResult()
        self.updateButtons()
        
        if self.settings.shouldSearchIncrementally {
            NSApp.sendAction(#selector((any TextFinderClient).incrementalSearch), to: nil, from: nil)
        }
    }
    
    
    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        
        switch commandSelector {
            case #selector(NSResponder.cancelOperation(_:)):
                self.close(control)
                return true
                
            default:
                return false
        }
    }
    
    
    // MARK: Private Methods
    
    private func syncFromSharedSettings() {
        
        if self.searchField.stringValue != self.settings.findString {
            self.searchField.stringValue = self.settings.findString
        }
    }
    
    
    private func updateButtons() {
        
        let isEnabled = !self.settings.findString.isEmpty
        self.previousButton.isEnabled = isEnabled
        self.nextButton.isEnabled = isEnabled
    }
    
    
    private func updateResultField() {
        
        self.resultField.stringValue = self.result.flatMap { $0.positionMessage ?? $0.message } ?? ""
        self.resultField.toolTip = self.result?.accessibilityPositionMessage ?? self.result?.message
    }
    
    
    private func clearResult() {
        
        self.result = nil
        self.resultClientIdentifier = nil
        self.updateResultField()
    }
    
    
    @IBAction private func findPrevious(_ sender: Any?) {
        
        guard !self.settings.findString.isEmpty else { return NSSound.beep() }
        
        self.performMatchAction(#selector((any TextFinderClient).matchPrevious), sender: sender)
    }
    
    
    @IBAction private func findNext(_ sender: Any?) {
        
        guard !self.settings.findString.isEmpty else { return NSSound.beep() }
        
        self.performMatchAction(#selector((any TextFinderClient).matchNext), sender: sender)
    }
    
    
    @IBAction private func close(_ sender: Any?) {
        
        self.dismissHandler()
    }
    
    
    @IBAction private func submitSearch(_ sender: Any?) {
        
        if NSApp.currentEvent?.modifierFlags.contains(.shift) == true {
            self.findPrevious(sender)
        } else {
            self.findNext(sender)
        }
    }
    
    
    private func performMatchAction(_ action: Selector, sender: Any?) {
        
        NSApp.sendAction(action, to: nil, from: nil)
        
        Task { @MainActor [weak self] in
            self?.view.window?.makeFirstResponderDiscardingMarkedText(self?.searchField)
        }
    }
}
