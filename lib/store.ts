import { create } from 'zustand'
import { Task } from '@/types/database'

interface KanbanStore {
    activeTask: Task | null
    setActiveTask: (task: Task | null) => void
    isTaskModalOpen: boolean
    setTaskModalOpen: (isOpen: boolean) => void
    view: 'board' | 'calendar'
    setView: (view: 'board' | 'calendar') => void
    searchQuery: string
    setSearchQuery: (query: string) => void
}

export const useKanbanStore = create<KanbanStore>((set) => ({
    activeTask: null,
    setActiveTask: (task) => set({ activeTask: task }),
    isTaskModalOpen: false,
    setTaskModalOpen: (isOpen) => set({ isTaskModalOpen: isOpen }),
    view: 'board',
    setView: (view) => set({ view }),
    searchQuery: '',
    setSearchQuery: (query) => set({ searchQuery: query }),
}))
