//
//  FindBarState.swift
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

import Observation

enum FindBarMode: Equatable {
    
    case liveSearch
    case findAndReplace
    case grep
}


@MainActor @Observable final class FindBarState {
    
    private(set) var mode: FindBarMode?
    
    
    init(mode: FindBarMode? = nil) {
        
        self.mode = mode
    }
    
    
    var isPresented: Bool {
        
        self.mode != nil
    }
    
    
    func present(_ mode: FindBarMode) {
        
        self.mode = mode
    }
    
    
    func dismiss() {
        
        self.mode = nil
    }
}
