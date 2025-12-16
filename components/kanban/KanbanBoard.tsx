'use client'

import { useState } from 'react'
import {
    DndContext,
    DragOverlay,
    DragStartEvent,
    DragEndEvent,
    DragOverEvent,
    useSensor,
    useSensors,
    PointerSensor,
    KeyboardSensor,
    closestCorners
} from '@dnd-kit/core'
import { sortableKeyboardCoordinates } from '@dnd-kit/sortable'
import { KanbanColumn } from './KanbanColumn'
import { TaskCard } from './TaskCard'
import { useTasks, useTaskMutations } from '@/lib/hooks/use-kanban'
import { Task, TaskStatus } from '@/types/database'
import { createPortal } from 'react-dom'

const COLUMNS: { id: TaskStatus; title: string }[] = [
    { id: 'backlog', title: 'Backlog' },
    { id: 'todo', title: 'To Do' },
    { id: 'in-progress', title: 'In Progress' },
    { id: 'done', title: 'Done' }
]

interface KanbanBoardProps {
    onTaskClick: (task: Task) => void
    onAddClick: (status: TaskStatus) => void
}

export function KanbanBoard({ onTaskClick, onAddClick }: KanbanBoardProps) {
    const { data: tasks = [] } = useTasks()
    const { updateTask } = useTaskMutations()
    const [activeTask, setActiveTask] = useState<Task | null>(null)

    const sensors = useSensors(
        useSensor(PointerSensor, {
            activationConstraint: {
                distance: 8,
            },
        }),
        useSensor(KeyboardSensor, {
            coordinateGetter: sortableKeyboardCoordinates,
        })
    )

    const onDragStart = (event: DragStartEvent) => {
        if (event.active.data.current?.type === 'Task') {
            setActiveTask(event.active.data.current.task)
        }
    }

    const onDragEnd = (event: DragEndEvent) => {
        setActiveTask(null)
    }

    const onDragOver = async (event: DragOverEvent) => {
        const { active, over } = event
        if (!over) return

        const activeId = active.id
        const overId = over.id

        // Find the task
        const activeTask = tasks.find(t => t.id === activeId)
        if (!activeTask) return

        // If over a column
        const overColumn = COLUMNS.find(col => col.id === overId)
        if (overColumn && activeTask.status !== overColumn.id) {
            updateTask.mutate({ id: activeTask.id, status: overColumn.id })
            return
        }

        // If over another task
        const overTask = tasks.find(t => t.id === overId)
        if (overTask && activeTask.status !== overTask.status) {
            updateTask.mutate({ id: activeTask.id, status: overTask.status })
        }
    }

    return (
        <DndContext
            sensors={sensors}
            collisionDetection={closestCorners}
            onDragStart={onDragStart}
            onDragEnd={onDragEnd}
            onDragOver={onDragOver}
        >
            <div className="grid h-full grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4 overflow-y-auto p-4 custom-scrollbar">
                {COLUMNS.map(col => (
                    <KanbanColumn
                        key={col.id}
                        id={col.id}
                        title={col.title}
                        tasks={tasks.filter(t => t.status === col.id)}
                        onTaskClick={onTaskClick}
                        onAddClick={onAddClick}
                    />
                ))}
            </div>

            {createPortal(
                <DragOverlay>
                    {activeTask && (
                        <TaskCard
                            task={activeTask}
                            onClick={() => { }}
                        />
                    )}
                </DragOverlay>,
                document.body
            )}
        </DndContext>
    )
}
