//
//  Sprinter_DTEBundle.swift
//  Sprinter DTE
//
//  Created by Steve on 8/7/26.
//

import WidgetKit
import SwiftUI

@main
struct Sprinter_DTEBundle: WidgetBundle {
    var body: some Widget {
        Sprinter_DTE()
        Sprinter_DTEControl()
        Sprinter_DTELiveActivity()
    }
}
