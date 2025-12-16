/**
 * Calculate new position for drag and drop reordering
 */
export const calculatePosition = (
    draggedIndex: number,
    targetIndex: number,
    items: Array<{ position: number }>
): number => {
    // Moving to empty list
    if (items.length === 0) return 0

    // Moving to beginning
    if (targetIndex === 0) {
        return Math.max(0, (items[0]?.position || 1000) - 1000)
    }

    // Moving to end
    if (targetIndex >= items.length) {
        const lastPos = items[items.length - 1]?.position || 0
        return lastPos + 1000
    }

    // Moving between items
    const prevPos = items[targetIndex - 1]?.position || 0
    const nextPos = items[targetIndex]?.position || prevPos + 2000

    return Math.floor((prevPos + nextPos) / 2)
}

/**
 * Reorder items after position calculation
 */
export const reorderItems = <T extends { id: string; position: number }>(
    items: T[],
    sourceId: string,
    destinationIndex: number
): { items: T[]; updates: Array<{ id: string; position: number }> } => {
    const sorted = [...items].sort((a, b) => a.position - b.position)
    const sourceIndex = sorted.findIndex(item => item.id === sourceId)

    if (sourceIndex === -1) return { items: sorted, updates: [] }
    if (sourceIndex === destinationIndex) return { items: sorted, updates: [] }

    const [removed] = sorted.splice(sourceIndex, 1)
    sorted.splice(destinationIndex, 0, removed)

    // Recalculate positions
    const updates: Array<{ id: string; position: number }> = []
    sorted.forEach((item, index) => {
        const newPosition = index * 1000
        if (item.position !== newPosition) {
            item.position = newPosition
            updates.push({ id: item.id, position: newPosition })
        }
    })

    return { items: sorted, updates }
}
