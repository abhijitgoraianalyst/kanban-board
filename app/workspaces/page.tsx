'use client'

import { useState, useEffect } from 'react'
import { KanbanBoard } from '@/components/kanban/KanbanBoard'
import { TaskForm } from '@/components/kanban/TaskForm'
import { Task, TaskStatus } from '@/types/database'
import { Button } from '@/components/ui/button'
import { Plus, Sun, Moon, LogOut, Menu } from 'lucide-react'
import { createClient } from '@/lib/supabase/client'
import { useRouter } from 'next/navigation'
import { Sidebar } from '@/components/layout/Sidebar'

import { useQueryClient } from '@tanstack/react-query'
import { VoiceAgent } from '@/components/voice/VoiceAgent'
import { useTasks, useTaskMutations } from '@/lib/hooks/use-kanban'
import { isBefore, startOfDay } from 'date-fns'

export default function WorkspacesPage() {
    const [isTaskModalOpen, setTaskModalOpen] = useState(false)
    const [isSidebarOpen, setSidebarOpen] = useState(false)
    const [activeTask, setActiveTask] = useState<Task | null>(null)
    const [modalDefaultStatus, setModalDefaultStatus] = useState<TaskStatus>('backlog')
    const [isDarkMode, setIsDarkMode] = useState(false)
    const router = useRouter()
    const supabase = createClient()
    const queryClient = useQueryClient()

    const { data: tasks = [] } = useTasks()
    const { updateTask } = useTaskMutations()

    // Handle dark mode toggle
    const toggleDarkMode = () => {
        setIsDarkMode(!isDarkMode)
        document.documentElement.classList.toggle('dark')
    }

    const handleLogout = async () => {
        await supabase.auth.signOut()
        router.push('/login')
    }

    const handleTaskClick = (task: Task) => {
        setActiveTask(task)
        setModalDefaultStatus(task.status)
        setTaskModalOpen(true)
    }

    const handleAddClick = (status: TaskStatus = 'backlog') => {
        setActiveTask(null)
        setModalDefaultStatus(status)
        setTaskModalOpen(true)
    }

    const handleVoiceTaskCreated = () => {
        queryClient.invalidateQueries({ queryKey: ['tasks'] })
    }

    // Check for tasks to archive on load
    useEffect(() => {
        if (!tasks.length) return

        const checkAndArchiveTasks = async () => {
            const today = startOfDay(new Date())

            const tasksToArchive = tasks.filter(task => {
                if (task.status !== 'done') return false

                // Parse updated_at date
                const updatedDate = new Date(task.updated_at)

                // If updated before today (i.e., yesterday or earlier), archive it
                return isBefore(updatedDate, today)
            })

            if (tasksToArchive.length > 0) {
                console.log(`Archiving ${tasksToArchive.length} tasks...`)
                // Execute updates sequentially or Promise.all - doing sequentially for safety here
                for (const task of tasksToArchive) {
                    await updateTask.mutateAsync({ id: task.id, status: 'archived' })
                }
            }
        }

        checkAndArchiveTasks()
    }, [tasks, updateTask])

    return (
        <div className="flex h-screen flex-col bg-gray-50 dark:bg-gray-900 transition-colors">
            {/* Header */}
            <header className="flex h-14 items-center justify-between border-b bg-white px-6 dark:bg-gray-800 dark:border-gray-700">
                <div className="flex items-center gap-4">
                    <Button variant="ghost" size="icon" onClick={() => setSidebarOpen(true)}>
                        <Menu size={20} />
                    </Button>
                    <h1 className="text-xl font-bold text-gray-900 dark:text-white">My Board</h1>
                </div>

                <div className="flex items-center gap-2">
                    <Button variant="ghost" size="icon" onClick={toggleDarkMode}>
                        {isDarkMode ? <Sun size={20} /> : <Moon size={20} />}
                    </Button>
                    <Button onClick={() => handleAddClick('backlog')}>
                        <Plus size={16} className="mr-2" />
                        New Task
                    </Button>
                    <Button variant="ghost" size="icon" onClick={handleLogout}>
                        <LogOut size={20} />
                    </Button>
                </div>
            </header>

            {/* Main Board Area */}
            <main className="flex-1 overflow-hidden p-4">
                <KanbanBoard
                    onTaskClick={handleTaskClick}
                    onAddClick={handleAddClick}
                />
            </main>

            {/* Task Modal */}
            <TaskForm
                isOpen={isTaskModalOpen}
                onClose={() => setTaskModalOpen(false)}
                task={activeTask}
                defaultStatus={modalDefaultStatus}
            />

            {/* Sidebar */}
            <Sidebar isOpen={isSidebarOpen} onClose={() => setSidebarOpen(false)} />

            {/* Voice Agent */}
            <VoiceAgent onTaskCreated={handleVoiceTaskCreated} />
        </div>
    )
}
