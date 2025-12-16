'use client'

import { Card as CardUI } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { MoreHorizontal, Calendar, Tag, CheckSquare, Clock } from 'lucide-react'
import { Task } from '@/types/database'
import { cn } from '@/lib/utils'
import { format } from 'date-fns'
import { useSortable } from '@dnd-kit/sortable'
import { CSS } from '@dnd-kit/utilities'

interface TaskCardProps {
    task: Task
    onClick: (task: Task) => void
}

export function TaskCard({ task, onClick }: TaskCardProps) {
    const {
        attributes,
        listeners,
        setNodeRef,
        transform,
        transition,
    } = useSortable({
        id: task.id,
        data: {
            type: 'Task',
            task,
        },
    })

    const style = {
        transform: CSS.Transform.toString(transform),
        transition,
    }

    const priorityColors = {
        high: 'bg-red-500 hover:bg-red-600',
        medium: 'bg-amber-500 hover:bg-amber-600',
        low: 'bg-blue-500 hover:bg-blue-600',
    }

    return (
        <div
            ref={setNodeRef}
            style={style}
            {...attributes}
            {...listeners}
            className="group relative mb-3"
            onClick={() => onClick(task)}
        >
            <CardUI className="cursor-pointer p-3 shadow-sm transition-all hover:shadow-md dark:bg-gray-800 border-l-4 border-l-transparent hover:border-l-primary">
                <div className="flex items-start justify-between">
                    <h3 className="text-sm font-medium leading-tight text-gray-900 dark:text-gray-100 line-clamp-2">
                        {task.title}
                    </h3>
                    <button className="opacity-0 group-hover:opacity-100 transition-opacity p-1 text-gray-500 hover:text-gray-700 dark:text-gray-400">
                        <MoreHorizontal size={16} />
                    </button>
                </div>

                {task.description && (
                    <p className="mt-2 text-xs text-gray-500 dark:text-gray-400 line-clamp-2">
                        {task.description}
                    </p>
                )}

                <div className="mt-3 flex flex-wrap items-center gap-2">
                    <Badge
                        variant="secondary"
                        className={cn("text-[10px] px-1.5 py-0", priorityColors[task.priority], "text-white border-0")}
                    >
                        {task.priority}
                    </Badge>

                    {task.due_date && (
                        <div className={cn(
                            "flex items-center text-[10px]",
                            new Date(task.due_date) < new Date() ? "text-red-500 font-bold" : "text-gray-500 dark:text-gray-400"
                        )}>
                            <Calendar size={12} className="mr-1" />
                            {format(new Date(task.due_date), 'MMM d')}
                        </div>
                    )}

                    {task.estimated_mins && (
                        <div className="flex items-center text-[10px] text-gray-500 dark:text-gray-400">
                            <Clock size={12} className="mr-1" />
                            {task.estimated_mins}m
                        </div>
                    )}

                    {task.subtasks?.length > 0 && (
                        <div className="flex items-center text-[10px] text-gray-500 dark:text-gray-400">
                            <CheckSquare size={12} className="mr-1" />
                            {task.subtasks.filter(t => t.completed).length}/{task.subtasks.length}
                        </div>
                    )}
                </div>

                {task.tags && task.tags.length > 0 && (
                    <div className="mt-2 flex flex-wrap gap-1">
                        {task.tags.map(tag => (
                            <span key={tag} className="inline-flex items-center px-1.5 py-0.5 rounded text-[10px] font-medium bg-gray-100 text-gray-800 dark:bg-gray-700 dark:text-gray-300">
                                <Tag size={10} className="mr-1" />
                                {tag}
                            </span>
                        ))}
                    </div>
                )}
            </CardUI>
        </div>
    )
}
