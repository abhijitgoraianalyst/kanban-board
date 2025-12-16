import { CardPriority } from '@/types/database'
import { format, isToday, isTomorrow, isYesterday, isPast, differenceInDays } from 'date-fns'

/**
 * Format date for display
 */
export const formatDate = (date: Date | string): string => {
    const dateObj = typeof date === 'string' ? new Date(date) : date
    if (isNaN(dateObj.getTime())) return ''
    return format(dateObj, 'yyyy-MM-dd')
}

/**
 * Format date for human-readable display
 */
export const formatDateRelative = (date: Date | string): string => {
    const dateObj = typeof date === 'string' ? new Date(date) : date
    if (isNaN(dateObj.getTime())) return ''

    if (isToday(dateObj)) return 'Today'
    if (isTomorrow(dateObj)) return 'Tomorrow'
    if (isYesterday(dateObj)) return 'Yesterday'

    const days = differenceInDays(dateObj, new Date())
    if (days > 0 && days < 7) return `In ${days} days`
    if (days < 0 && days > -7) return `${Math.abs(days)} days ago`

    return format(dateObj, 'MMM d, yyyy')
}

/**
 * Check if date is overdue
 */
export const isOverdue = (date: Date | string | null): boolean => {
    if (!date) return false
    const dateObj = typeof date === 'string' ? new Date(date) : date
    return isPast(dateObj) && !isToday(dateObj)
}

/**
 * Get priority color classes (matching source UI)
 */
export const getPriorityColor = (priority: CardPriority): string => {
    switch (priority) {
        case 'high':
            return 'text-red-600 bg-red-100 dark:bg-red-900/30 dark:text-red-400'
        case 'medium':
            return 'text-amber-600 bg-amber-100 dark:bg-amber-900/30 dark:text-amber-400'
        case 'low':
            return 'text-blue-600 bg-blue-100 dark:bg-blue-900/30 dark:text-blue-400'
        default:
            return 'text-gray-600 bg-gray-100 dark:text-gray-400 dark:bg-gray-800'
    }
}

/**
 * Get priority label
 */
export const getPriorityLabel = (priority: CardPriority): string => {
    return priority.toUpperCase()
}
