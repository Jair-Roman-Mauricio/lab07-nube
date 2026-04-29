import { useState, useEffect, useCallback } from 'react'

const API = '/api'

// Color único por instancia backend
const INSTANCE_COLORS = {
  'Backend 1': '#3b82f6',
  'Backend 2': '#10b981',
  'Backend 3': '#f59e0b',
}
function instanceColor(name) {
  return INSTANCE_COLORS[name] ?? '#6b7280'
}

export default function App() {
  const [tasks, setTasks] = useState([])
  const [newTask, setNewTask] = useState('')
  const [lastServer, setLastServer] = useState(null)
  const [history, setHistory] = useState([])
  const [loading, setLoading] = useState(false)

  const pushHistory = (instance, action) =>
    setHistory((prev) => [{ instance, action, ts: Date.now() }, ...prev.slice(0, 14)])

  // ── Fetch Tasks ──────────────────────────────────────────────────
  const fetchTasks = useCallback(async () => {
    try {
      const res = await fetch(`${API}/tasks`)
      const data = await res.json()
      setTasks(data.tasks ?? [])
      setLastServer(data.servedBy)
      pushHistory(data.servedBy, 'GET /api/tasks')
    } catch (err) {
      console.error('fetchTasks error:', err)
    }
  }, [])

  // ── Health check ─────────────────────────────────────────────────
  const checkHealth = useCallback(async () => {
    try {
      const res = await fetch(`${API}/health`)
      const data = await res.json()
      setLastServer(data.instance)
      pushHistory(data.instance, 'GET /api/health')
    } catch (err) {
      console.error('health error:', err)
    }
  }, [])

  useEffect(() => {
    fetchTasks()
  }, [fetchTasks])

  // ── Agregar tarea ─────────────────────────────────────────────────
  const handleAdd = async (e) => {
    e.preventDefault()
    if (!newTask.trim()) return
    setLoading(true)
    try {
      const res = await fetch(`${API}/tasks`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ title: newTask.trim() }),
      })
      const data = await res.json()
      pushHistory(data.servedBy, 'POST /api/tasks')
      setNewTask('')
      await fetchTasks()
    } catch (err) {
      console.error('add error:', err)
    } finally {
      setLoading(false)
    }
  }

  // ── Eliminar tarea ────────────────────────────────────────────────
  const handleDelete = async (id) => {
    try {
      const res = await fetch(`${API}/tasks/${id}`, { method: 'DELETE' })
      const data = await res.json()
      pushHistory(data.servedBy, `DELETE /api/tasks/${id}`)
      await fetchTasks()
    } catch (err) {
      console.error('delete error:', err)
    }
  }

  return (
    <div className="app">
      {/* ── Header ─────────────────────────────────────────────── */}
      <header className="header">
        <h1>Laboratorio · Balanceador de Carga</h1>
        <p>Nginx Round Robin → 3 Backends (Node.js) → PostgreSQL</p>
        {lastServer && (
          <span
            className="badge"
            style={{ background: instanceColor(lastServer) }}
          >
            Última respuesta: <strong>{lastServer}</strong>
          </span>
        )}
      </header>

      <main className="grid">
        {/* ── Panel de tareas ──────────────────────────────────── */}
        <section className="card">
          <h2>Gestión de Tareas</h2>

          <form onSubmit={handleAdd} className="form">
            <input
              type="text"
              value={newTask}
              onChange={(e) => setNewTask(e.target.value)}
              placeholder="Escribe una nueva tarea..."
              disabled={loading}
              maxLength={200}
            />
            <button type="submit" disabled={loading || !newTask.trim()}>
              {loading ? '…' : 'Agregar'}
            </button>
          </form>

          <ul className="task-list">
            {tasks.length === 0 && (
              <li className="empty">Sin tareas — agrega una arriba.</li>
            )}
            {tasks.map((t) => (
              <li key={t.id} className="task-item">
                <span className="task-title">{t.title}</span>
                <button
                  className="btn-del"
                  onClick={() => handleDelete(t.id)}
                  title="Eliminar tarea"
                >
                  ✕
                </button>
              </li>
            ))}
          </ul>
        </section>

        {/* ── Panel de historial de peticiones ─────────────────── */}
        <section className="card">
          <div className="hist-header">
            <h2>Historial de peticiones</h2>
            <button className="btn-health" onClick={checkHealth}>
              Ping health
            </button>
          </div>
          <p className="hint">
            Cada request es atendida por un backend diferente (Round Robin).
          </p>

          <ul className="hist-list">
            {history.length === 0 && (
              <li className="empty">Sin peticiones aún.</li>
            )}
            {history.map((h) => (
              <li key={h.ts} className="hist-item">
                <span
                  className="dot"
                  style={{ background: instanceColor(h.instance) }}
                />
                <span
                  className="inst"
                  style={{ color: instanceColor(h.instance) }}
                >
                  {h.instance}
                </span>
                <span className="act">{h.action}</span>
              </li>
            ))}
          </ul>

          <div className="legend">
            {Object.entries(INSTANCE_COLORS).map(([name, color]) => (
              <span key={name} style={{ color }}>
                ● {name}
              </span>
            ))}
          </div>
        </section>
      </main>
    </div>
  )
}
