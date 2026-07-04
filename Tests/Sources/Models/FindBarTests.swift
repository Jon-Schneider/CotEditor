//
//  FindBarTests.swift
//  Tests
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
import Testing
@testable import CotEditor

@MainActor struct FindBarTests {
    
    @Test func findBarStateIsHiddenByDefault() {
        
        let state = FindBarState()
        
        #expect(!state.isPresented)
        #expect(state.mode == nil)
    }
    
    
    @Test func liveSearchPresentationSetsMode() {
        
        let state = FindBarState()
        
        state.present(.liveSearch)
        
        #expect(state.isPresented)
        #expect(state.mode == .liveSearch)
    }
    
    
    @Test func dismissClearsPresentedMode() {
        
        let state = FindBarState(mode: .liveSearch)
        
        state.dismiss()
        
        #expect(!state.isPresented)
        #expect(state.mode == nil)
    }
    
    
    @Test func liveSearchMenuItemIsPresentAndCustomizable() throws {
        
        let menuItem = try #require(self.menuItem(in: NSApp.mainMenu, titled: "Live Search"))
        
        #expect(menuItem.action == #selector(ContentViewController.showLiveSearch(_:)))
        #expect(KeyBindingManager.shared.defaultKeyBindings.contains {
            $0.action == #selector(ContentViewController.showLiveSearch(_:)) && $0.tag == menuItem.tag
        })
    }
    
    
    private func menuItem(in menu: NSMenu?, titled title: String) -> NSMenuItem? {
        
        guard let menu else { return nil }
        
        for item in menu.items {
            if item.title == title {
                return item
            }
            if let item = self.menuItem(in: item.submenu, titled: title) {
                return item
            }
        }
        
        return nil
    }
}
