'use client'

import { useState, useEffect } from 'react'
import { Task, TaskStatus, TaskPriority } from '@/types/database'
import { Dialog, DialogContent, DialogHeader, DialogTitle, DialogFooter } from '@/components/ui/dialog'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import { Label } from '@/components/ui/label'
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select'
import { useTaskMutations } from '@/lib/hooks/use-kanban'

interface TaskFormProps {
    isOpen: boolean
    onClose: () => void
    task?: Task | null
    defaultStatus?: TaskStatus
}

export function TaskForm({ isOpen, onClose, task, defaultStatus = 'backlog' }: TaskFormProps) {
    const { addTask, updateTask, deleteTask } = useTaskMutations()
    const [formData, setFormData] = useState<Partial<Task>>({
        title: '',
        description: '',
        status: defaultStatus,
        priority: 'medium',
    })

    useEffect(() => {
        if (task) {
            setFormData(task)
        } else {
            setFormData({
                title: '',
                description: '',
                status: defaultStatus,
                priority: 'medium',
            })
        }
    }, [task, defaultStatus, isOpen])

    const handleSubmit = async (e: React.FormEvent) => {
        e.preventDefault()
        if (!formData.title) return

        if (task) {
            updateTask.mutate({ id: task.id, ...formData })
        } else {
            addTask.mutate(formData)
        }
        onClose()
    }

    const handleDelete = async () => {
        if (task && confirm('Are you sure you want to delete this task?')) {
            try {
                await deleteTask.mutateAsync(task.id)
                onClose()
            } catch (error: any) {
                console.error('Delete failed:', error)
                alert('Failed to delete task: ' + (error.message || 'Unknown error'))
            }
        }
    }

    return (
        <Dialog open={isOpen} onOpenChange={onClose}>
            <DialogContent className="sm:max-w-[425px]">
                <DialogHeader>
                    <DialogTitle>{task ? 'Edit Task' : 'Create Task'}</DialogTitle>
                </DialogHeader>
                <form onSubmit={handleSubmit} className="space-y-4">
                    <div className="space-y-2">
                        <Label htmlFor="title">Title</Label>
                        <Input
                            id="title"
                            value={formData.title}
                            onChange={(e) => setFormData({ ...formData, title: e.target.value })}
                            required
                        />
                    </div>

                    <div className="space-y-2">
                        <Label htmlFor="description">Description</Label>
                        <Textarea
                            id="description"
                            value={formData.description || ''}
                            onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                        />
                    </div>

                    <div className="grid grid-cols-2 gap-4">
                        <div className="space-y-2">
                            <Label htmlFor="priority">Priority</Label>
                            <Select
                                value={formData.priority}
                                onValueChange={(value: TaskPriority) => setFormData({ ...formData, priority: value })}
                            >
                                <SelectTrigger>
                                    <SelectValue placeholder="Select priority" />
                                </SelectTrigger>
                                <SelectContent>
                                    <SelectItem value="low">Low</SelectItem>
                                    <SelectItem value="medium">Medium</SelectItem>
                                    <SelectItem value="high">High</SelectItem>
                                </SelectContent>
                            </Select>
                        </div>

                        <div className="space-y-2">
                            <Label htmlFor="status">Status</Label>
                            <Select
                                value={formData.status}
                                onValueChange={(value: TaskStatus) => setFormData({ ...formData, status: value })}
                            >
                                <SelectTrigger>
                                    <SelectValue placeholder="Select status" />
                                </SelectTrigger>
                                <SelectContent>
                                    <SelectItem value="backlog">Backlog</SelectItem>
                                    <SelectItem value="todo">To Do</SelectItem>
                                    <SelectItem value="in-progress">In Progress</SelectItem>
                                    <SelectItem value="done">Done</SelectItem>
                                </SelectContent>
                            </Select>
                        </div>
                    </div>

                    <DialogFooter className="flex justify-between sm:justify-between">
                        {task && (
                            <Button type="button" variant="destructive" onClick={handleDelete}>
                                Delete
                            </Button>
                        )}
                        <div className="flex gap-2">
                            <Button type="button" variant="outline" onClick={onClose}>Cancel</Button>
                            <Button type="submit">{task ? 'Save Changes' : 'Create Task'}</Button>
                        </div>
                    </DialogFooter>
                </form>
            </DialogContent>
        </Dialog>
    )
}
