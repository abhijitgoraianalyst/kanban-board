'use client'

import { useState } from 'react'
import { Button } from '@/components/ui/button'
import { X, CheckSquare, LayoutDashboard } from 'lucide-react'
import { useRouter, usePathname } from 'next/navigation'
import { cn } from '@/lib/utils'

interface SidebarProps {
    isOpen: boolean
    onClose: () => void
}

export function Sidebar({ isOpen, onClose }: SidebarProps) {
    const router = useRouter()
    const pathname = usePathname()

    const handleNavigate = (path: string) => {
        router.push(path)
        onClose()
    }

    return (
        <>
            {/* Overlay */}
            {isOpen && (
                <div
                    className="fixed inset-0 z-40 bg-black/50 backdrop-blur-sm transition-opacity"
                    onClick={onClose}
                />
            )}

            {/* Sidebar */}
            <div
                className={cn(
                    "fixed inset-y-0 left-0 z-50 w-64 transform bg-white p-6 shadow-xl transition-transform duration-300 dark:bg-gray-800",
                    isOpen ? "translate-x-0" : "-translate-x-full"
                )}
            >
                <div className="flex items-center justify-between mb-8">
                    <h2 className="text-xl font-bold dark:text-white">Menu</h2>
                    <Button variant="ghost" size="icon" onClick={onClose}>
                        <X className="h-5 w-5" />
                    </Button>
                </div>

                <nav className="space-y-2">
                    <Button
                        variant={pathname === '/workspaces' ? "secondary" : "ghost"}
                        className="w-full justify-start"
                        onClick={() => handleNavigate('/workspaces')}
                    >
                        <LayoutDashboard className="mr-2 h-5 w-5" />
                        Board
                    </Button>
                    <Button
                        variant={pathname === '/workspaces/completed' ? "secondary" : "ghost"}
                        className="w-full justify-start"
                        onClick={() => handleNavigate('/workspaces/completed')}
                    >
                        <CheckSquare className="mr-2 h-5 w-5" />
                        Completed Tasks
                    </Button>
                </nav>
            </div>
        </>
    )
}
