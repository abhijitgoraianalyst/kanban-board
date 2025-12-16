'use client'

import { useDroppable } from '@dnd-kit/core'
import { SortableContext, verticalListSortingStrategy } from '@dnd-kit/sortable'
import { Task, TaskStatus } from '@/types/database'
import { TaskCard } from './TaskCard'
import { cn } from '@/lib/utils'
import { MoreHorizontal, Plus } from 'lucide-react'
import { Button } from '@/components/ui/button'

interface KanbanColumnProps {
    id: TaskStatus
    title: string
    tasks: Task[]
    onTaskClick: (task: Task) => void
    onAddClick: (status: TaskStatus) => void
}

export function KanbanColumn({ id, title, tasks, onTaskClick, onAddClick }: KanbanColumnProps) {
    const { setNodeRef } = useDroppable({
        id: id,
    })

    return (
        <div className="flex h-full w-full min-w-[300px] flex-col rounded-lg bg-gray-100 dark:bg-gray-900/50">
            <div className="flex items-center justify-between p-3 border-b border-gray-200 dark:border-gray-800">
                <div className="flex items-center gap-2">
                    <h2 className="text-sm font-semibold text-gray-700 dark:text-gray-200">{title}</h2>
                    <span className="flex h-5 min-w-5 items-center justify-center rounded-full bg-gray-200 px-1.5 text-xs font-medium text-gray-600 dark:bg-gray-800 dark:text-gray-400">
                        {tasks.length}
                    </span>
                </div>
                <div className="flex gap-1">
                    <Button variant="ghost" size="icon" className="h-6 w-6" onClick={() => onAddClick(id)}>
                        <Plus size={14} />
                    </Button>
                    <Button variant="ghost" size="icon" className="h-6 w-6">
                        <MoreHorizontal size={14} />
                    </Button>
                </div>
            </div>

            <div className="flex-1 overflow-y-auto p-2 custom-scrollbar" ref={setNodeRef}>
                <SortableContext items={tasks.map(t => t.id)} strategy={verticalListSortingStrategy}>
                    <div className="flex flex-col gap-1 min-h-[100px]">
                        {tasks.map(task => (
                            <TaskCard key={task.id} task={task} onClick={onTaskClick} />
                        ))}
                        {tasks.length === 0 && (
                            <div className="flex h-24 items-center justify-center rounded-md border-2 border-dashed border-gray-300 dark:border-gray-700">
                                <p className="text-xs text-gray-400">Drop tasks here</p>
                            </div>
                        )}
                    </div>
                </SortableContext>
            </div>

            <div className="p-2">
                <Button
                    variant="ghost"
                    className="w-full justify-start text-gray-500 hover:text-gray-900 dark:text-gray-400 dark:hover:text-gray-100"
                    onClick={() => onAddClick(id)}
                >
                    <Plus size={14} className="mr-2" />
                    Add Task
                </Button>
            </div>
        </div>
    )
}
