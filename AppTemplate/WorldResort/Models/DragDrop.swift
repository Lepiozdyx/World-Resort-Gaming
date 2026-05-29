//
//  DragDrop.swift
//  WorldResort
//
//  Created by Alex on 13.04.2025.
//

import SwiftUI


class DraggableState: ObservableObject {
    
    enum DragType: Equatable {
        case key(roomNumber: Int, roomType: RoomType)
        case bell
        case brush
        
        static func == (lhs: DragType, rhs: DragType) -> Bool {
            switch (lhs, rhs) {
            case (.bell, .bell):
                return true
            case (.brush, .brush):
                return true
            case let (.key(lhsNumber, lhsType), .key(rhsNumber, rhsType)):
                return lhsNumber == rhsNumber && lhsType == rhsType
            default:
                return false
            }
        }
    }
    
    
    struct DragInfo: Equatable {
        let type: DragType
        var position: CGPoint
        
        static func == (lhs: DragInfo, rhs: DragInfo) -> Bool {
            return lhs.type == rhs.type &&
                   lhs.position.x == rhs.position.x &&
                   lhs.position.y == rhs.position.y
        }
    }
    
    
    @Published var currentDrag: DragInfo? = nil
    
    
    func startDragging(type: DragType, position: CGPoint) {
        currentDrag = DragInfo(type: type, position: position)
    }
    
    
    func updatePosition(to position: CGPoint) {
        guard let drag = currentDrag else { return }
        currentDrag = DragInfo(type: drag.type, position: position)
    }
    
    
    func stopDragging() {
        currentDrag = nil
    }
}


struct DropTargetModifier: ViewModifier {
    let isActive: Bool
    let dragType: DraggableState.DragType?
    let onDrop: (DraggableState.DragType) -> Bool
    @ObservedObject var draggableState: DraggableState
    @State private var isTargeted = false
    @State private var previousDrag: DraggableState.DragInfo? = nil
    @State private var dropTargetRect: CGRect = .zero
    
    func body(content: Content) -> some View {
        content
            .background(
                
                GeometryReader { geometry in
                    Color.clear
                        .preference(key: DropTargetPreferenceKey.self, value: geometry.frame(in: .global))
                        .onPreferenceChange(DropTargetPreferenceKey.self) { rect in
                            dropTargetRect = rect
                        }
                }
            )
            .onChange(of: draggableState.currentDrag) { newValue in
                
                let oldValue = previousDrag
                
                previousDrag = newValue
                
                
                if let drag = newValue {
                    isTargeted = dropTargetRect.contains(drag.position)
                } else if oldValue != nil && newValue == nil && isTargeted {
                    
                    if let oldDrag = oldValue {
                        let success = onDrop(oldDrag.type)
                        
                        if !success {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                draggableState.stopDragging()
                            }
                        }
                    }
                    isTargeted = false
                } else {
                    isTargeted = false
                }
            }
    }
}


struct DropTargetPreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}


struct DraggableModifier: ViewModifier {
    let type: DraggableState.DragType
    let isEnabled: Bool
    @ObservedObject var draggableState: DraggableState
    
    func body(content: Content) -> some View {
        content
            .opacity(draggableState.currentDrag?.type != type ? 1 : 0)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { value in
                        if !isEnabled { return }
                        
                        if draggableState.currentDrag == nil {
                            
                            draggableState.startDragging(type: type, position: value.location)
                        } else {
                            
                            draggableState.updatePosition(to: value.location)
                        }
                    }
                    .onEnded { _ in
                        if !isEnabled { return }
                        
                        
                        draggableState.stopDragging()
                    }
            )
    }
}


extension View {
    func draggable(type: DraggableState.DragType, isEnabled: Bool = true, draggableState: DraggableState) -> some View {
        modifier(DraggableModifier(type: type, isEnabled: isEnabled, draggableState: draggableState))
    }
    
    func dropTarget(isActive: Bool = true, dragType: DraggableState.DragType? = nil, draggableState: DraggableState, onDrop: @escaping (DraggableState.DragType) -> Bool) -> some View {
        modifier(DropTargetModifier(isActive: isActive, dragType: dragType, onDrop: onDrop, draggableState: draggableState))
    }
}
