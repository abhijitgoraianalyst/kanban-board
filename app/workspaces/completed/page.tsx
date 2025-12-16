'use client'

import { useState } from 'react'
import { useRouter } from 'next/navigation'
import { Sidebar } from '@/components/layout/Sidebar'
import { Button } from '@/components/ui/button'
import { Menu, Sun, Moon, LogOut, RotateCcw, Trash2 } from 'lucide-react'
import { createClient } from '@/lib/supabase/client'
import { useTasks, useTaskMutations } from '@/lib/hooks/use-kanban'
import { format } from 'date-fns'

export default function CompletedTasksPage() {
    const [isSidebarOpen, setSidebarOpen] = useState(false)
    const [isDarkMode, setIsDarkMode] = useState(false)
    const router = useRouter()
    const supabase = createClient()
    const { data: tasks = [] } = useTasks()
    const { updateTask, deleteTask } = useTaskMutations()

    // Filter only archived tasks
    const archivedTasks = tasks.filter(t => t.status === 'archived')
        .sort((a, b) => new Date(b.updated_at).getTime() - new Date(a.updated_at).getTime())

    // Handle dark mode toggle
    const toggleDarkMode = () => {
        setIsDarkMode(!isDarkMode)
        document.documentElement.classList.toggle('dark')
    }

    const handleLogout = async () => {
        await supabase.auth.signOut()
        router.push('/login')
    }

    const handleRestore = (id: string) => {
        updateTask.mutate({ id, status: 'done' })
    }

    const handleDelete = (id: string) => {
        if (confirm('Are you sure you want to permanently delete this task?')) {
            deleteTask.mutate(id)
        }
    }

    return (
        <div className="flex h-screen flex-col bg-gray-50 dark:bg-gray-900 transition-colors">
            {/* Header */}
            <header className="flex h-14 items-center justify-between border-b bg-white px-6 dark:bg-gray-800 dark:border-gray-700">
                <div className="flex items-center gap-4">
                    <Button variant="ghost" size="icon" onClick={() => setSidebarOpen(true)}>
                        <Menu size={20} />
                    </Button>
                    <h1 className="text-xl font-bold text-gray-900 dark:text-white">Completed Tasks</h1>
                </div>

                <div className="flex items-center gap-2">
                    <Button variant="ghost" size="icon" onClick={toggleDarkMode}>
                        {isDarkMode ? <Sun size={20} /> : <Moon size={20} />}
                    </Button>
                    <Button variant="ghost" size="icon" onClick={handleLogout}>
                        <LogOut size={20} />
                    </Button>
                </div>
            </header>

            {/* Main Content Area */}
            <main className="flex-1 overflow-auto p-6">
                <div className="mx-auto max-w-4xl">
                    <div className="rounded-lg border bg-white shadow-sm dark:bg-gray-800 dark:border-gray-700">
                        <div className="p-6">
                            <h2 className="text-lg font-semibold mb-4 dark:text-white">Archived Tasks</h2>
                            {archivedTasks.length === 0 ? (
                                <p className="text-gray-500 text-center py-8">No archived tasks found.</p>
                            ) : (
                                <div className="space-y-4">
                                    {archivedTasks.map(task => (
                                        <div
                                            key={task.id}
                                            className="flex items-center justify-between p-4 rounded-lg border border-gray-100 bg-gray-50 dark:bg-gray-900 dark:border-gray-700"
                                        >
                                            <div>
                                                <h3 className="font-medium dark:text-white">{task.title}</h3>
                                                <p className="text-sm text-gray-500">
                                                    Completed: {format(new Date(task.updated_at), 'PPP')}
                                                </p>
                                            </div>
                                            <div className="flex gap-2">
                                                <Button
                                                    variant="outline"
                                                    size="sm"
                                                    onClick={() => handleRestore(task.id)}
                                                    title="Restore to Board"
                                                >
                                                    <RotateCcw className="h-4 w-4" />
                                                </Button>
                                                <Button
                                                    variant="destructive"
                                                    size="sm"
                                                    onClick={() => handleDelete(task.id)}
                                                    title="Delete Permanently"
                                                >
                                                    <Trash2 className="h-4 w-4" />
                                                </Button>
                                            </div>
                                        </div>
                                    ))}
                                </div>
                            )}
                        </div>
                    </div>
                </div>
            </main>

            <Sidebar isOpen={isSidebarOpen} onClose={() => setSidebarOpen(false)} />
        </div>
    )
}
