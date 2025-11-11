import React, { useEffect, useState } from 'react'

const API_URL = import.meta.env.VITE_API_URL || 'http://localhost:3000'

export default function App() {
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [token, setToken] = useState(localStorage.getItem('token') || '')
  const [profile, setProfile] = useState(null)
  const [message, setMessage] = useState('')

  useEffect(() => {
    if (!token) return
    fetch(`${API_URL}/auth/profile`, {
      headers: { Authorization: `Bearer ${token}` },
    })
      .then(r => (r.ok ? r.json() : Promise.reject(r)))
      .then(setProfile)
      .catch(() => setProfile(null))
  }, [token])

  const handleAuth = async (path) => {
    setMessage('')
    try {
      const res = await fetch(`${API_URL}/auth/${path}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email, password }),
      })
      const data = await res.json()
      if (!res.ok) throw new Error(data.message || 'Request failed')
      setToken(data.access_token)
      localStorage.setItem('token', data.access_token)
      setMessage(`${path} thành công`)
    } catch (e) {
      setMessage(e.message)
    }
  }

  const logout = () => {
    setToken('')
    localStorage.removeItem('token')
    setProfile(null)
  }

  return (
    <div style={{ maxWidth: 480, margin: '40px auto', fontFamily: 'system-ui, sans-serif' }}>
      <h2>React + NestJS + MySQL (JWT Demo)</h2>
      <p>API: {API_URL}</p>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
        <input placeholder="Email" value={email} onChange={e => setEmail(e.target.value)} />
        <input placeholder="Password" type="password" value={password} onChange={e => setPassword(e.target.value)} />
        <div style={{ display: 'flex', gap: 8 }}>
          <button onClick={() => handleAuth('register')}>Đăng ký</button>
          <button onClick={() => handleAuth('login')}>Đăng nhập</button>
          {token && <button onClick={logout}>Đăng xuất</button>}
        </div>
        {message && <div style={{ color: 'tomato' }}>{message}</div>}
      </div>
      <hr />
      <h3>Profile được bảo vệ</h3>
      {!token && <p>Hãy đăng nhập để xem profile.</p>}
      {token && (
        <pre style={{ background: '#f6f6f6', padding: 12, borderRadius: 6 }}>
{JSON.stringify(profile, null, 2)}
        </pre>
      )}
    </div>
  )
}

