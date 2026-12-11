import { useState, useEffect, useCallback } from "react";
import {
  LayoutDashboard, Users, GraduationCap, CalendarCheck, Settings,
  LogOut, ChevronRight, Sun, Moon, Search, TrendingUp, TrendingDown,
  AlertTriangle, BookOpen, Clock, CheckCircle, XCircle,
  Bell, RefreshCw, BarChart3, UserCheck,
  Wifi, WifiOff, Award, Database
} from "lucide-react";
import { BarChart, Bar, XAxis, YAxis, Tooltip, ResponsiveContainer, LineChart, Line, CartesianGrid } from "recharts";

const createClient = (url, key) => {
  const headers = { "Content-Type": "application/json", "apikey": key, "Authorization": `Bearer ${key}` };
  const from = (table) => ({
    select: (cols = "*") => ({
      _table: table, _cols: cols, _filters: [], _order: null, _limit: null,
      eq(col, val) { this._filters.push(`${col}=eq.${val}`); return this; },
      order(col, opts) { this._order = `${col}=${opts?.ascending === false ? "desc" : "asc"}`; return this; },
      limit(n) { this._limit = n; return this; },
      async then(resolve, reject) {
        try {
          let u = `${url}/rest/v1/${this._table}?select=${encodeURIComponent(this._cols)}`;
          this._filters.forEach(f => u += `&${f}`);
          if (this._order) u += `&order=${this._order}`;
          if (this._limit) u += `&limit=${this._limit}`;
          const r = await fetch(u, { headers: { ...headers, "Prefer": "return=representation" } });
          const data = await r.json();
          if (!r.ok) resolve({ data: null, error: data });
          else resolve({ data, error: null });
        } catch(e) { reject({ data: null, error: e }); }
      }
    }),
  });
  const auth = {
    signInWithPassword: async ({ email, password }) => {
      const r = await fetch(`${url}/auth/v1/token?grant_type=password`, {
        method: "POST", headers, body: JSON.stringify({ email, password })
      });
      const data = await r.json();
      if (!r.ok) return { data: null, error: data };
      sessionStorage.setItem("lotus_session", JSON.stringify(data));
      return { data, error: null };
    },
    signOut: async () => {
      const s = JSON.parse(sessionStorage.getItem("lotus_session") || "null");
      if (s?.access_token) {
        await fetch(`${url}/auth/v1/logout`, { method: "POST", headers: { ...headers, "Authorization": `Bearer ${s.access_token}` } });
      }
      sessionStorage.removeItem("lotus_session");
      return { error: null };
    },
    getSession: () => {
      const s = JSON.parse(sessionStorage.getItem("lotus_session") || "null");
      return { data: { session: s }, error: null };
    },
  };
  return { from, auth };
};

const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL ?? "";
const SUPABASE_KEY = import.meta.env.VITE_SUPABASE_ANON_KEY ?? "";

const D = {
  bg: "#070b14",
  surface: "#0b1120",
  card: "#0e1628",
  border: "#162036",
  borderHover: "#1e2f4e",
  text: "#e8edf8",
  muted: "#4e6080",
  dim: "#1e3050",
  accent: "#c8a45a",
  accentBg: "rgba(200,164,90,0.08)",
  accentBorder: "rgba(200,164,90,0.2)",
  green: "#3dba7b",
  greenBg: "rgba(61,186,123,0.09)",
  red: "#e05f5f",
  redBg: "rgba(224,95,95,0.09)",
  blue: "#4e8ef7",
  blueBg: "rgba(78,142,247,0.10)",
  amber: "#e0953f",
  amberBg: "rgba(224,149,63,0.09)",
};
const L = {
  bg: "#f2f1ee",
  surface: "#ffffff",
  card: "#fafaf8",
  border: "#e4e2db",
  borderHover: "#ccc9c0",
  text: "#18181f",
  muted: "#7a7870",
  dim: "#c8c5bc",
  accent: "#a07830",
  accentBg: "rgba(160,120,48,0.07)",
  accentBorder: "rgba(160,120,48,0.18)",
  green: "#228a55",
  greenBg: "rgba(34,138,85,0.07)",
  red: "#c43c3c",
  redBg: "rgba(196,60,60,0.07)",
  blue: "#2d5fc7",
  blueBg: "rgba(45,95,199,0.07)",
  amber: "#b56b1a",
  amberBg: "rgba(181,107,26,0.07)",
};

function initials(name) {
  return name?.split(" ").map(n => n[0]).join("").slice(0, 2).toUpperCase() || "??";
}

function Avatar({ name, size = 34, accent }) {
  const colors = ["#c8a45a", "#5b8df0", "#3dba7b", "#e05f5f", "#a06ff0", "#e0953f"];
  const idx = name?.charCodeAt(0) % colors.length || 0;
  const c = accent || colors[idx];
  return (
    <div style={{
      width: size, height: size, borderRadius: size * 0.3, flexShrink: 0,
      background: `${c}18`, border: `1px solid ${c}33`,
      display: "flex", alignItems: "center", justifyContent: "center",
      fontSize: size * 0.32, fontWeight: 700, color: c,
      letterSpacing: "0.01em", fontFamily: "'Plus Jakarta Sans', sans-serif",
    }}>{initials(name)}</div>
  );
}

function Badge({ children, color, bg }) {
  return (
    <span style={{
      display: "inline-flex", alignItems: "center", gap: 4, fontSize: 11,
      fontWeight: 600, letterSpacing: "0.05em", textTransform: "uppercase",
      color, background: bg, padding: "2px 8px", borderRadius: 4,
    }}>{children}</span>
  );
}

function StatCard({ label, value, sub, icon: Icon, color, bg, trend, t }) {
  return (
    <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "20px 22px", display: "flex", flexDirection: "column", gap: 12 }}>
      <div style={{ display: "flex", alignItems: "flex-start", justifyContent: "space-between" }}>
        <div style={{ width: 38, height: 38, borderRadius: 10, background: bg, display: "flex", alignItems: "center", justifyContent: "center" }}>
          <Icon size={18} color={color} />
        </div>
        {trend !== undefined && (
          <div style={{ display: "flex", alignItems: "center", gap: 3, fontSize: 12, color: trend >= 0 ? t.green : t.red, fontWeight: 600 }}>
            {trend >= 0 ? <TrendingUp size={12} /> : <TrendingDown size={12} />}{Math.abs(trend)}%
          </div>
        )}
      </div>
      <div>
        <div style={{ fontSize: 26, fontWeight: 800, color: t.text, letterSpacing: "-0.04em", lineHeight: 1 }}>{value}</div>
        <div style={{ fontSize: 12, color: t.muted, marginTop: 4, fontWeight: 500 }}>{label}</div>
        {sub && <div style={{ fontSize: 11, color: t.muted, marginTop: 3 }}>{sub}</div>}
      </div>
    </div>
  );
}

function CustomTooltip({ active, payload, label, t }) {
  if (!active || !payload?.length) return null;
  return (
    <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 10, padding: "10px 14px", fontSize: 12, color: t.text, boxShadow: "0 8px 24px rgba(0,0,0,0.2)" }}>
      <div style={{ color: t.muted, marginBottom: 4, fontWeight: 600 }}>{label}</div>
      {payload.map((p, i) => (
        <div key={i} style={{ color: p.color, fontWeight: 700 }}>{p.name}: {p.value}{p.name === "rate" ? "%" : ""}</div>
      ))}
    </div>
  );
}

function LoadingSpinner({ size = 16, color }) {
  return <div style={{ width: size, height: size, border: `2px solid transparent`, borderTopColor: color || "#c8a45a", borderRadius: "50%", animation: "spin 0.7s linear infinite", display: "inline-block" }} />;
}

function ConnBadge({ connected, t }) {
  return (
    <div style={{ display: "flex", alignItems: "center", gap: 5, fontSize: 11, color: connected ? t.green : t.amber, fontWeight: 600, background: connected ? t.greenBg : t.amberBg, padding: "3px 10px", borderRadius: 20, letterSpacing: "0.03em" }}>
      {connected ? <Wifi size={10} /> : <WifiOff size={10} />}
      {connected ? "Live" : "Offline"}
    </div>
  );
}

function EmptyState({ t, icon: Icon, title, sub }) {
  return (
    <div style={{ display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", padding: "60px 20px", gap: 12 }}>
      <div style={{ width: 52, height: 52, borderRadius: 14, background: t.accentBg, border: `1px solid ${t.accentBorder}`, display: "flex", alignItems: "center", justifyContent: "center" }}>
        <Icon size={22} color={t.accent} />
      </div>
      <div style={{ fontSize: 15, fontWeight: 700, color: t.text }}>{title}</div>
      <div style={{ fontSize: 13, color: t.muted, textAlign: "center", maxWidth: 280 }}>{sub}</div>
    </div>
  );
}

export default function App() {
  const [dark, setDark] = useState(true);
  const t = dark ? D : L;

  const [page, setPage] = useState("login");
  const [nav, setNav] = useState("dashboard");
  const [user, setUser] = useState(null);
  const [sb, setSb] = useState(() => SUPABASE_URL && SUPABASE_KEY ? createClient(SUPABASE_URL, SUPABASE_KEY) : null);
  const [connected, setConnected] = useState(false);

  const [email, setEmail] = useState("");
  const [pw, setPw] = useState("");
  const [loginErr, setLoginErr] = useState("");
  const [loggingIn, setLoggingIn] = useState(false);

  // All state starts empty — only real DB data is shown
  const [teachers, setTeachers] = useState([]);
  const [students, setStudents] = useState([]);
  const [attendance, setAttendance] = useState([]);
  const [enrollments, setEnrollments] = useState([]);
  const [classRooms, setClassRooms] = useState([]);
  const [subjects, setSubjects] = useState([]);
  const [loading, setLoading] = useState(false);
  const [lastRefresh, setLastRefresh] = useState(new Date());
  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [notifications] = useState(0);

  useEffect(() => {
    if (sb && page === "app") fetchAllData(sb, null);
  }, [sb, page]);

  const fetchAllData = useCallback(async (client, authUser) => {
    if (!client) return;
    setLoading(true);
    try {
      const sessionData = JSON.parse(sessionStorage.getItem("lotus_session") || "null");
      const userId = authUser?.id || sessionData?.user?.id || null;

      const [staffRes, enrollRes, attRes, classRes, subRes, timetableRes] = await Promise.all([
        client.from("staff_positions").select("id,user_id,position,department,created_at"),
        client.from("student_enrollments").select("id,student_id,class_id,academic_year,status,created_at"),
        client.from("student_attendance").select("student_id,class_id,attendance_date,status,marked_by"),
        client.from("class_rooms").select("id,name,section,academic_year,schedule,resources,created_at"),
        client.from("subjects").select("id,name,code,created_at"),
        client.from("timetable_entries").select("id,class_id,subject_id,teacher_id,day_of_week,period_number,start_time,end_time,room"),
      ]);

      // Staff / teachers
      if (!staffRes.error && staffRes.data?.length) {
        setTeachers(staffRes.data.map(r => ({
          id: r.id,
          name: r.user_id || "Staff Member",
          position: r.position,
          department: r.department || "—",
          status: "active",
          joined: r.created_at,
        })));
      } else {
        setTeachers([]);
      }

      // Student enrollments
      if (!enrollRes.error && enrollRes.data?.length) {
        setStudents(enrollRes.data.map(r => ({
          id: r.id,
          student_id: r.student_id,
          class_id: r.class_id,
          academic_year: r.academic_year,
          status: r.status || "active",
          enrolled_date: r.created_at,
        })));
        setEnrollments(enrollRes.data);
      } else {
        setStudents([]);
        setEnrollments([]);
      }

      // Attendance records — aggregate by date for charts
      if (!attRes.error && attRes.data?.length) {
        // Group by month for the chart
        const byMonth = {};
        attRes.data.forEach(r => {
          if (!r.attendance_date) return;
          const d = new Date(r.attendance_date);
          const key = d.toLocaleString("en", { month: "short" });
          if (!byMonth[key]) byMonth[key] = { month: key, present: 0, absent: 0, late: 0 };
          if (r.status === "present") byMonth[key].present++;
          else if (r.status === "absent") byMonth[key].absent++;
          else byMonth[key].late++;
        });
        const chartData = Object.values(byMonth).map(m => ({
          ...m,
          rate: m.present + m.absent > 0 ? Math.round((m.present / (m.present + m.absent)) * 100) : 0,
        }));
        setAttendance(chartData);
      } else {
        setAttendance([]);
      }

      // Class rooms
      if (!classRes.error && classRes.data?.length) {
        setClassRooms(classRes.data);
      } else {
        setClassRooms([]);
      }

      // Subjects
      if (!subRes.error && subRes.data?.length) {
        setSubjects(subRes.data);
      } else {
        setSubjects([]);
      }

      setConnected(true);
      setLastRefresh(new Date());
    } catch {
      setConnected(false);
    }
    setLoading(false);
  }, []);

  const handleLogin = async () => {
    if (!email || !pw) { setLoginErr("Enter your credentials."); return; }
    setLoggingIn(true);
    setLoginErr("");
    if (sb) {
      const { data, error } = await sb.auth.signInWithPassword({ email, password: pw });
      if (error) {
        setLoginErr("Invalid credentials. Please try again.");
      } else {
        const u = data.user || data;
        setUser({ email: u.email, name: u.user_metadata?.full_name || u.email?.split("@")[0] || "Admin", role: u.user_metadata?.role || "admin", id: u.id });
        setPage("app");
        await fetchAllData(sb, u);
      }
    } else {
      setLoginErr("No database connection. Check VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY.");
    }
    setLoggingIn(false);
  };

  const handleLogout = async () => {
    if (sb) await sb.auth.signOut();
    setUser(null); setPage("login"); setConnected(false);
    setTeachers([]); setStudents([]); setAttendance([]);
    setClassRooms([]); setSubjects([]); setEnrollments([]);
  };

  // Computed values from real data only
  const activeEnrollments = students.filter(s => s.status === "active" || s.status === "active");
  const presentTotal = attendance.reduce((a, m) => a + (m.present || 0), 0);
  const absentTotal = attendance.reduce((a, m) => a + (m.absent || 0), 0);
  const avgAttendance = presentTotal + absentTotal > 0 ? Math.round((presentTotal / (presentTotal + absentTotal)) * 100) : 0;

  const filteredStudents = students.filter(s => {
    const matchSearch = !search || s.student_id?.toLowerCase().includes(search.toLowerCase()) || s.academic_year?.toLowerCase().includes(search.toLowerCase());
    const matchStatus = statusFilter === "all" || s.status === statusFilter;
    return matchSearch && matchStatus;
  });

  const navItems = [
    { id: "dashboard", label: "Dashboard", Icon: LayoutDashboard },
    { id: "classrooms", label: "Classrooms", Icon: BookOpen },
    { id: "enrollments", label: "Enrollments", Icon: GraduationCap },
    { id: "attendance", label: "Attendance", Icon: CalendarCheck },
    { id: "subjects", label: "Subjects", Icon: BarChart3 },
    { id: "staff", label: "Staff", Icon: Users },
    { id: "settings", label: "Settings", Icon: Settings },
  ];

  const CSS = `
    @import url('https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@300;400;500;600;700;800&display=swap');
    *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
    html, body, #root { height: 100%; width: 100%; overflow: hidden; }
    body { font-family: 'Plus Jakarta Sans', system-ui, sans-serif; }
    input, button, select { font-family: inherit; }
    input:focus, select:focus { outline: none; }
    input::placeholder { color: ${t.dim}; }
    ::-webkit-scrollbar { width: 4px; height: 0px; }
    ::-webkit-scrollbar-track { background: transparent; }
    ::-webkit-scrollbar-thumb { background: ${t.border}; border-radius: 4px; }
    @keyframes spin { to { transform: rotate(360deg); } }
    @keyframes fadeIn { from { opacity: 0; transform: translateY(6px); } to { opacity: 1; transform: none; } }
    .lotus-nav-btn { transition: background 0.12s, color 0.12s; }
    .lotus-nav-btn:hover { background: ${t.accentBg} !important; color: ${t.accent} !important; }
    .lotus-row:hover td { background: ${t.accentBg} !important; }
    .lotus-btn-pri { transition: opacity 0.15s, transform 0.15s; }
    .lotus-btn-pri:hover { opacity: 0.88; transform: translateY(-1px); }
    .lotus-input:focus { border-color: ${t.accent} !important; box-shadow: 0 0 0 3px ${t.accentBg}; }
  `;

  // ─── LOGIN PAGE ─────────────────────────────────────────────────────────────
  if (page === "login") {
    return (
      <div style={{ width: "100vw", height: "100vh", background: t.bg, display: "flex", alignItems: "center", justifyContent: "center", overflow: "hidden" }}>
        <style>{CSS}</style>
        {/* Background decoration */}
        <div style={{ position: "fixed", inset: 0, pointerEvents: "none" }}>
          <div style={{ position: "absolute", top: "15%", left: "50%", transform: "translateX(-50%)", width: 800, height: 800, borderRadius: "50%", background: `radial-gradient(circle, ${t.accent}06 0%, transparent 60%)` }} />
          <svg style={{ position: "absolute", inset: 0, width: "100%", height: "100%", opacity: 0.02 }}>
            <defs><pattern id="g" width="48" height="48" patternUnits="userSpaceOnUse"><path d="M 48 0 L 0 0 0 48" fill="none" stroke={t.text} strokeWidth="0.6" /></pattern></defs>
            <rect width="100%" height="100%" fill="url(#g)" />
          </svg>
        </div>
        <div style={{ width: 400, padding: "0 20px", position: "relative", zIndex: 1 }}>
          <div style={{ textAlign: "center", marginBottom: 32 }}>
            <div style={{ width: 52, height: 52, borderRadius: 14, margin: "0 auto 16px", background: `linear-gradient(135deg, ${t.accent}20, ${t.accent}40)`, border: `1px solid ${t.accentBorder}`, display: "flex", alignItems: "center", justifyContent: "center" }}>
              <BookOpen size={22} color={t.accent} />
            </div>
            <div style={{ fontWeight: 800, fontSize: 28, color: t.text, letterSpacing: "-0.05em" }}>LOTUS</div>
            <div style={{ fontSize: 13, color: t.muted, marginTop: 4, fontWeight: 500 }}>Academic CRM · Admin Portal</div>
          </div>
          <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 16, padding: "28px 24px" }}>
            {[
              { label: "Email", val: email, set: setEmail, ph: "you@school.edu", type: "email" },
              { label: "Password", val: pw, set: setPw, ph: "••••••••••", type: "password" },
            ].map((f, i) => (
              <div key={f.label} style={{ marginBottom: i === 0 ? 14 : 18 }}>
                <label style={{ fontSize: 11, color: t.muted, fontWeight: 600, textTransform: "uppercase", letterSpacing: "0.07em", display: "block", marginBottom: 6 }}>{f.label}</label>
                <input className="lotus-input" type={f.type} value={f.val} onChange={e => f.set(e.target.value)}
                  onKeyDown={e => e.key === "Enter" && handleLogin()} placeholder={f.ph}
                  style={{ width: "100%", background: t.bg, border: `1px solid ${t.border}`, borderRadius: 10, padding: "10px 13px", color: t.text, fontSize: 14, transition: "border 0.15s, box-shadow 0.15s" }} />
              </div>
            ))}
            {loginErr && (
              <div style={{ background: t.redBg, border: `1px solid ${t.red}30`, borderRadius: 9, padding: "9px 13px", marginBottom: 14, fontSize: 12, color: t.red, display: "flex", gap: 7, alignItems: "center" }}>
                <AlertTriangle size={13} /> {loginErr}
              </div>
            )}
            <button className="lotus-btn-pri" onClick={handleLogin}
              style={{ width: "100%", background: t.accent, border: "none", borderRadius: 10, padding: "12px", color: "#070b14", fontSize: 14, fontWeight: 700, cursor: "pointer", display: "flex", alignItems: "center", justifyContent: "center", gap: 8 }}>
              {loggingIn ? <LoadingSpinner color="#070b14" /> : "Sign In"}
            </button>
          </div>
          <div style={{ display: "flex", justifyContent: "center", marginTop: 16 }}>
            <button onClick={() => setDark(d => !d)} style={{ background: "none", border: `1px solid ${t.border}`, borderRadius: 8, padding: "5px 14px", color: t.muted, fontSize: 12, cursor: "pointer", display: "flex", gap: 5, alignItems: "center" }}>
              {dark ? <Sun size={11} /> : <Moon size={11} />} {dark ? "Light mode" : "Dark mode"}
            </button>
          </div>
        </div>
      </div>
    );
  }

  // ─── DASHBOARD ──────────────────────────────────────────────────────────────
  const renderDashboard = () => (
    <div style={{ animation: "fadeIn 0.3s ease" }}>
      <div style={{ marginBottom: 24 }}>
        <div style={{ fontSize: 20, fontWeight: 800, color: t.text, letterSpacing: "-0.04em" }}>
          Good {new Date().getHours() < 12 ? "morning" : new Date().getHours() < 17 ? "afternoon" : "evening"}, {user?.name?.split(" ")[0]}
        </div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 3, fontWeight: 500 }}>
          {new Date().toLocaleDateString("en-IN", { weekday: "long", day: "numeric", month: "long", year: "numeric" })}
        </div>
      </div>
      <div style={{ display: "grid", gridTemplateColumns: "repeat(4, 1fr)", gap: 14, marginBottom: 20 }}>
        <StatCard t={t} label="Total Enrollments" value={students.length || "—"} sub={students.length ? `${activeEnrollments.length} active` : "No data yet"} icon={GraduationCap} color={t.blue} bg={t.blueBg} />
        <StatCard t={t} label="Staff Positions" value={teachers.length || "—"} sub={teachers.length ? `${teachers.length} records` : "No data yet"} icon={Users} color={t.accent} bg={t.accentBg} />
        <StatCard t={t} label="Avg Attendance" value={attendance.length ? `${avgAttendance}%` : "—"} sub={attendance.length ? "From attendance records" : "No data yet"} icon={CalendarCheck} color={t.green} bg={t.greenBg} />
        <StatCard t={t} label="Classrooms" value={classRooms.length || "—"} sub={classRooms.length ? `${subjects.length} subjects` : "No data yet"} icon={Database} color={t.amber} bg={t.amberBg} />
      </div>

      {attendance.length > 0 ? (
        <div style={{ display: "grid", gridTemplateColumns: "1.6fr 1fr", gap: 14, marginBottom: 14 }}>
          <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "20px 22px" }}>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 18 }}>
              <div style={{ fontSize: 13, fontWeight: 700, color: t.text }}>Monthly Attendance</div>
              <div style={{ display: "flex", gap: 14 }}>
                {[{ c: t.green, l: "Present" }, { c: t.red, l: "Absent" }].map(x => (
                  <div key={x.l} style={{ display: "flex", alignItems: "center", gap: 5, fontSize: 11, color: t.muted }}>
                    <div style={{ width: 8, height: 8, borderRadius: 2, background: x.c }} />{x.l}
                  </div>
                ))}
              </div>
            </div>
            <ResponsiveContainer width="100%" height={180}>
              <BarChart data={attendance} barGap={3} barCategoryGap="30%">
                <CartesianGrid strokeDasharray="3 3" stroke={t.border} vertical={false} />
                <XAxis dataKey="month" tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} />
                <YAxis tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} width={36} />
                <Tooltip content={<CustomTooltip t={t} />} cursor={{ fill: t.accentBg }} />
                <Bar dataKey="present" fill={t.green} radius={[4, 4, 0, 0]} name="present" />
                <Bar dataKey="absent" fill={t.red} radius={[4, 4, 0, 0]} name="absent" opacity={0.7} />
              </BarChart>
            </ResponsiveContainer>
          </div>
          <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "20px 22px" }}>
            <div style={{ fontSize: 13, fontWeight: 700, color: t.text, marginBottom: 18 }}>Attendance Rate</div>
            <ResponsiveContainer width="100%" height={180}>
              <LineChart data={attendance}>
                <CartesianGrid strokeDasharray="3 3" stroke={t.border} vertical={false} />
                <XAxis dataKey="month" tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} />
                <YAxis domain={[0, 100]} tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} width={30} tickFormatter={v => `${v}%`} />
                <Tooltip content={<CustomTooltip t={t} />} cursor={{ stroke: t.accent, strokeWidth: 1 }} />
                <Line type="monotone" dataKey="rate" stroke={t.accent} strokeWidth={2} dot={{ fill: t.accent, r: 3 }} name="rate" />
              </LineChart>
            </ResponsiveContainer>
          </div>
        </div>
      ) : (
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, marginBottom: 14 }}>
          <EmptyState t={t} icon={CalendarCheck} title="No attendance data" sub="Attendance records will appear here once data is loaded from the database." />
        </div>
      )}

      <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 14 }}>
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "20px 22px" }}>
          <div style={{ fontSize: 13, fontWeight: 700, color: t.text, marginBottom: 16 }}>Recent Enrollments</div>
          {students.length > 0 ? students.slice(0, 5).map((s, i) => (
            <div key={s.id} style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 0", borderBottom: i < Math.min(students.length, 5) - 1 ? `1px solid ${t.border}` : "none" }}>
              <Avatar name={s.student_id} size={32} />
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: 12, fontWeight: 600, color: t.text, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>{s.student_id}</div>
                <div style={{ fontSize: 11, color: t.muted }}>Year: {s.academic_year}</div>
              </div>
              <Badge color={s.status === "active" ? t.green : t.amber} bg={s.status === "active" ? t.greenBg : t.amberBg}>{s.status}</Badge>
            </div>
          )) : <EmptyState t={t} icon={GraduationCap} title="No enrollments" sub="Enrollment records will appear here." />}
        </div>
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "20px 22px" }}>
          <div style={{ fontSize: 13, fontWeight: 700, color: t.text, marginBottom: 16 }}>Classrooms</div>
          {classRooms.length > 0 ? classRooms.slice(0, 5).map((c, i) => (
            <div key={c.id} style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 0", borderBottom: i < Math.min(classRooms.length, 5) - 1 ? `1px solid ${t.border}` : "none" }}>
              <div style={{ width: 32, height: 32, borderRadius: 8, background: t.blueBg, border: `1px solid ${t.blue}22`, display: "flex", alignItems: "center", justifyContent: "center", flexShrink: 0 }}>
                <BookOpen size={14} color={t.blue} />
              </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: 13, fontWeight: 600, color: t.text }}>{c.name} — {c.section}</div>
                <div style={{ fontSize: 11, color: t.muted }}>Year: {c.academic_year}</div>
              </div>
            </div>
          )) : <EmptyState t={t} icon={Database} title="No classrooms" sub="Classroom records will appear here." />}
        </div>
      </div>
    </div>
  );

  // ─── CLASSROOMS ─────────────────────────────────────────────────────────────
  const renderClassrooms = () => (
    <div style={{ animation: "fadeIn 0.3s ease" }}>
      <div style={{ marginBottom: 22 }}>
        <div style={{ fontSize: 20, fontWeight: 800, color: t.text, letterSpacing: "-0.04em" }}>Classrooms</div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 3 }}>{classRooms.length} rooms</div>
      </div>
      {classRooms.length === 0 ? (
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14 }}>
          <EmptyState t={t} icon={Database} title="No classrooms found" sub="Classroom records from your class_rooms table will appear here." />
        </div>
      ) : (
        <div style={{ display: "grid", gridTemplateColumns: "repeat(3, 1fr)", gap: 14 }}>
          {classRooms.map(c => (
            <div key={c.id} style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "20px 22px" }}>
              <div style={{ display: "flex", alignItems: "center", gap: 10, marginBottom: 14 }}>
                <div style={{ width: 38, height: 38, borderRadius: 10, background: t.blueBg, display: "flex", alignItems: "center", justifyContent: "center" }}>
                  <BookOpen size={16} color={t.blue} />
                </div>
                <div>
                  <div style={{ fontSize: 14, fontWeight: 700, color: t.text }}>{c.name}</div>
                  <div style={{ fontSize: 11, color: t.muted }}>Section {c.section}</div>
                </div>
              </div>
              <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 8 }}>
                {[
                  { l: "Academic Year", v: c.academic_year },
                  { l: "Created", v: c.created_at ? new Date(c.created_at).toLocaleDateString("en-IN") : "—" },
                ].map(f => (
                  <div key={f.l} style={{ background: t.surface, borderRadius: 8, padding: "10px 12px" }}>
                    <div style={{ fontSize: 10, color: t.muted, fontWeight: 600, textTransform: "uppercase", letterSpacing: "0.06em", marginBottom: 4 }}>{f.l}</div>
                    <div style={{ fontSize: 13, fontWeight: 600, color: t.text }}>{f.v}</div>
                  </div>
                ))}
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );

  // ─── ENROLLMENTS ────────────────────────────────────────────────────────────
  const renderEnrollments = () => (
    <div style={{ animation: "fadeIn 0.3s ease" }}>
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 22 }}>
        <div>
          <div style={{ fontSize: 20, fontWeight: 800, color: t.text, letterSpacing: "-0.04em" }}>Enrollments</div>
          <div style={{ fontSize: 13, color: t.muted, marginTop: 3 }}>{filteredStudents.length} of {students.length} records</div>
        </div>
        <div style={{ display: "flex", gap: 10 }}>
          <div style={{ position: "relative" }}>
            <Search size={13} style={{ position: "absolute", left: 10, top: "50%", transform: "translateY(-50%)", color: t.muted }} />
            <input className="lotus-input" value={search} onChange={e => setSearch(e.target.value)} placeholder="Search by student ID…"
              style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 10, padding: "8px 12px 8px 30px", color: t.text, fontSize: 13, width: 200, transition: "border 0.15s" }} />
          </div>
          <select value={statusFilter} onChange={e => setStatusFilter(e.target.value)}
            style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 10, padding: "8px 12px", color: t.text, fontSize: 13, cursor: "pointer" }}>
            <option value="all">All Status</option>
            <option value="active">Active</option>
            <option value="inactive">Inactive</option>
          </select>
        </div>
      </div>
      <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, overflow: "hidden" }}>
        {filteredStudents.length === 0 ? (
          <EmptyState t={t} icon={GraduationCap} title="No enrollment records" sub="Enrollment data from student_enrollments will appear here once connected." />
        ) : (
          <div style={{ overflowX: "auto" }}>
            <table style={{ width: "100%", borderCollapse: "collapse" }}>
              <thead>
                <tr style={{ background: t.surface }}>
                  {["Student ID", "Class ID", "Academic Year", "Status", "Enrolled"].map(h => (
                    <th key={h} style={{ padding: "13px 18px", textAlign: "left", fontSize: 11, color: t.muted, fontWeight: 700, textTransform: "uppercase", letterSpacing: "0.07em", borderBottom: `1px solid ${t.border}`, whiteSpace: "nowrap" }}>{h}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {filteredStudents.map((s, i) => (
                  <tr key={s.id} className="lotus-row" style={{ borderBottom: i < filteredStudents.length - 1 ? `1px solid ${t.border}` : "none" }}>
                    <td style={{ padding: "13px 18px" }}>
                      <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                        <Avatar name={s.student_id} size={30} />
                        <span style={{ fontSize: 12, fontWeight: 600, color: t.text, fontFamily: "monospace" }}>{s.student_id?.slice(0, 8)}…</span>
                      </div>
                    </td>
                    <td style={{ padding: "13px 18px", fontSize: 12, color: t.muted, fontFamily: "monospace" }}>{s.class_id?.slice(0, 8)}…</td>
                    <td style={{ padding: "13px 18px", fontSize: 13, color: t.text, fontWeight: 500 }}>{s.academic_year}</td>
                    <td style={{ padding: "13px 18px" }}>
                      <Badge color={s.status === "active" ? t.green : t.amber} bg={s.status === "active" ? t.greenBg : t.amberBg}>
                        {s.status === "active" ? <CheckCircle size={9} /> : <Clock size={9} />} {s.status}
                      </Badge>
                    </td>
                    <td style={{ padding: "13px 18px", fontSize: 12, color: t.muted }}>{s.enrolled_date ? new Date(s.enrolled_date).toLocaleDateString("en-IN") : "—"}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );

  // ─── ATTENDANCE ─────────────────────────────────────────────────────────────
  const renderAttendance = () => (
    <div style={{ animation: "fadeIn 0.3s ease" }}>
      <div style={{ marginBottom: 22 }}>
        <div style={{ fontSize: 20, fontWeight: 800, color: t.text, letterSpacing: "-0.04em" }}>Attendance</div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 3 }}>Aggregated from student_attendance table</div>
      </div>
      <div style={{ display: "grid", gridTemplateColumns: "repeat(3, 1fr)", gap: 14, marginBottom: 20 }}>
        <StatCard t={t} label="Present (total)" value={presentTotal || "—"} icon={CheckCircle} color={t.green} bg={t.greenBg} />
        <StatCard t={t} label="Absent (total)" value={absentTotal || "—"} icon={XCircle} color={t.red} bg={t.redBg} />
        <StatCard t={t} label="Avg Rate" value={attendance.length ? `${avgAttendance}%` : "—"} icon={CalendarCheck} color={t.accent} bg={t.accentBg} />
      </div>
      {attendance.length > 0 ? (
        <>
          <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "24px", marginBottom: 14 }}>
            <div style={{ fontSize: 13, fontWeight: 700, color: t.text, marginBottom: 18 }}>Present vs Absent by Month</div>
            <ResponsiveContainer width="100%" height={240}>
              <BarChart data={attendance} barCategoryGap="35%">
                <CartesianGrid strokeDasharray="3 3" stroke={t.border} vertical={false} />
                <XAxis dataKey="month" tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} />
                <YAxis tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} width={36} />
                <Tooltip content={<CustomTooltip t={t} />} cursor={{ fill: t.accentBg }} />
                <Bar dataKey="present" fill={t.green} radius={[5, 5, 0, 0]} name="present" />
                <Bar dataKey="absent" fill={t.red} radius={[5, 5, 0, 0]} name="absent" opacity={0.75} />
              </BarChart>
            </ResponsiveContainer>
          </div>
          <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "24px" }}>
            <div style={{ fontSize: 13, fontWeight: 700, color: t.text, marginBottom: 18 }}>Attendance Rate %</div>
            <ResponsiveContainer width="100%" height={200}>
              <BarChart data={attendance} barCategoryGap="40%">
                <CartesianGrid strokeDasharray="3 3" stroke={t.border} vertical={false} />
                <XAxis dataKey="month" tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} />
                <YAxis domain={[0, 100]} tick={{ fontSize: 11, fill: t.muted }} axisLine={false} tickLine={false} tickFormatter={v => `${v}%`} width={40} />
                <Tooltip content={<CustomTooltip t={t} />} cursor={{ fill: t.accentBg }} />
                <Bar dataKey="rate" fill={t.accent} radius={[6, 6, 0, 0]} name="rate" />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </>
      ) : (
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14 }}>
          <EmptyState t={t} icon={CalendarCheck} title="No attendance records" sub="Attendance data from student_attendance will appear here once loaded." />
        </div>
      )}
    </div>
  );

  // ─── SUBJECTS ───────────────────────────────────────────────────────────────
  const renderSubjects = () => (
    <div style={{ animation: "fadeIn 0.3s ease" }}>
      <div style={{ marginBottom: 22 }}>
        <div style={{ fontSize: 20, fontWeight: 800, color: t.text, letterSpacing: "-0.04em" }}>Subjects</div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 3 }}>{subjects.length} subjects</div>
      </div>
      {subjects.length === 0 ? (
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14 }}>
          <EmptyState t={t} icon={BarChart3} title="No subjects found" sub="Subject records from the subjects table will appear here." />
        </div>
      ) : (
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, overflow: "hidden" }}>
          <table style={{ width: "100%", borderCollapse: "collapse" }}>
            <thead>
              <tr style={{ background: t.surface }}>
                {["Subject", "Code", "Created"].map(h => (
                  <th key={h} style={{ padding: "13px 20px", textAlign: "left", fontSize: 11, color: t.muted, fontWeight: 700, textTransform: "uppercase", letterSpacing: "0.07em", borderBottom: `1px solid ${t.border}` }}>{h}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {subjects.map((s, i) => (
                <tr key={s.id} className="lotus-row" style={{ borderBottom: i < subjects.length - 1 ? `1px solid ${t.border}` : "none" }}>
                  <td style={{ padding: "14px 20px" }}>
                    <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                      <div style={{ width: 32, height: 32, borderRadius: 8, background: t.blueBg, display: "flex", alignItems: "center", justifyContent: "center" }}>
                        <BarChart3 size={14} color={t.blue} />
                      </div>
                      <span style={{ fontSize: 13, fontWeight: 600, color: t.text }}>{s.name}</span>
                    </div>
                  </td>
                  <td style={{ padding: "14px 20px" }}>
                    <span style={{ background: t.accentBg, color: t.accent, fontSize: 12, fontWeight: 700, padding: "3px 10px", borderRadius: 6, fontFamily: "monospace" }}>{s.code}</span>
                  </td>
                  <td style={{ padding: "14px 20px", fontSize: 12, color: t.muted }}>{s.created_at ? new Date(s.created_at).toLocaleDateString("en-IN") : "—"}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );

  // ─── STAFF ──────────────────────────────────────────────────────────────────
  const renderStaff = () => (
    <div style={{ animation: "fadeIn 0.3s ease" }}>
      <div style={{ marginBottom: 22 }}>
        <div style={{ fontSize: 20, fontWeight: 800, color: t.text, letterSpacing: "-0.04em" }}>Staff Positions</div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 3 }}>{teachers.length} records</div>
      </div>
      {teachers.length === 0 ? (
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14 }}>
          <EmptyState t={t} icon={Users} title="No staff records" sub="Staff positions from the staff_positions table will appear here." />
        </div>
      ) : (
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, overflow: "hidden" }}>
          <div style={{ overflowX: "auto" }}>
            <table style={{ width: "100%", borderCollapse: "collapse" }}>
              <thead>
                <tr style={{ background: t.surface }}>
                  {["Staff ID", "Position", "Department", "Since"].map(h => (
                    <th key={h} style={{ padding: "13px 20px", textAlign: "left", fontSize: 11, color: t.muted, fontWeight: 700, textTransform: "uppercase", letterSpacing: "0.07em", borderBottom: `1px solid ${t.border}`, whiteSpace: "nowrap" }}>{h}</th>
                  ))}
                </tr>
              </thead>
              <tbody>
                {teachers.map((tc, i) => (
                  <tr key={tc.id} className="lotus-row" style={{ borderBottom: i < teachers.length - 1 ? `1px solid ${t.border}` : "none" }}>
                    <td style={{ padding: "14px 20px" }}>
                      <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                        <Avatar name={tc.id} size={32} />
                        <span style={{ fontSize: 12, color: t.muted, fontFamily: "monospace" }}>{tc.id?.slice(0, 12)}…</span>
                      </div>
                    </td>
                    <td style={{ padding: "14px 20px", fontSize: 13, fontWeight: 600, color: t.text }}>{tc.position}</td>
                    <td style={{ padding: "14px 20px", fontSize: 13, color: t.muted }}>{tc.department}</td>
                    <td style={{ padding: "14px 20px", fontSize: 12, color: t.muted }}>{tc.joined ? new Date(tc.joined).toLocaleDateString("en-IN") : "—"}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );

  // ─── SETTINGS ───────────────────────────────────────────────────────────────
  const renderSettings = () => (
    <div style={{ animation: "fadeIn 0.3s ease" }}>
      <div style={{ marginBottom: 22 }}>
        <div style={{ fontSize: 20, fontWeight: 800, color: t.text, letterSpacing: "-0.04em" }}>Settings</div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 3 }}>Account and platform info</div>
      </div>
      <div style={{ display: "grid", gap: 14, maxWidth: 560 }}>
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "22px 24px" }}>
          <div style={{ fontSize: 12, fontWeight: 700, color: t.accent, textTransform: "uppercase", letterSpacing: "0.08em", marginBottom: 18 }}>Account</div>
          {[{ l: "Name", v: user?.name }, { l: "Email", v: user?.email }, { l: "Role", v: user?.role }].map(f => (
            <div key={f.l} style={{ marginBottom: 14 }}>
              <label style={{ fontSize: 11, color: t.muted, fontWeight: 600, textTransform: "uppercase", letterSpacing: "0.07em", display: "block", marginBottom: 6 }}>{f.l}</label>
              <div style={{ background: t.surface, border: `1px solid ${t.border}`, borderRadius: 9, padding: "9px 13px", fontSize: 13, color: t.text }}>{f.v}</div>
            </div>
          ))}
        </div>
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "22px 24px" }}>
          <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 16 }}>
            <div style={{ fontSize: 12, fontWeight: 700, color: t.accent, textTransform: "uppercase", letterSpacing: "0.08em" }}>Database Tables</div>
            <ConnBadge connected={connected} t={t} />
          </div>
          {["staff_positions", "student_enrollments", "student_attendance", "class_rooms", "class_subjects", "timetable_entries", "subjects"].map(tbl => (
            <div key={tbl} style={{ display: "flex", alignItems: "center", gap: 8, padding: "7px 0", borderBottom: `1px solid ${t.border}` }}>
              <div style={{ width: 6, height: 6, borderRadius: 2, background: connected ? t.green : t.muted }} />
              <span style={{ fontSize: 12, color: t.text, fontFamily: "monospace" }}>{tbl}</span>
            </div>
          ))}
        </div>
        <div style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 14, padding: "22px 24px" }}>
          <div style={{ fontSize: 12, fontWeight: 700, color: t.accent, textTransform: "uppercase", letterSpacing: "0.08em", marginBottom: 16 }}>Data Summary</div>
          {[
            { l: "Staff Positions", v: teachers.length },
            { l: "Enrollments", v: students.length },
            { l: "Attendance Records", v: attendance.reduce((a, m) => a + m.present + m.absent, 0) },
            { l: "Classrooms", v: classRooms.length },
            { l: "Subjects", v: subjects.length },
          ].map(m => (
            <div key={m.l} style={{ display: "flex", justifyContent: "space-between", alignItems: "center", padding: "8px 0", borderBottom: `1px solid ${t.border}` }}>
              <span style={{ fontSize: 13, color: t.muted }}>{m.l}</span>
              <span style={{ fontSize: 13, fontWeight: 700, color: t.text }}>{m.v}</span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );

  const pages = {
    dashboard: renderDashboard,
    classrooms: renderClassrooms,
    enrollments: renderEnrollments,
    attendance: renderAttendance,
    subjects: renderSubjects,
    staff: renderStaff,
    settings: renderSettings,
  };

  // ─── MAIN APP LAYOUT ────────────────────────────────────────────────────────
  return (
    <div style={{ position: "fixed", inset: 0, background: t.bg, display: "flex", overflow: "hidden" }}>
      <style>{CSS}</style>

      {/* Sidebar */}
      <aside style={{ width: 220, flexShrink: 0, background: t.surface, borderRight: `1px solid ${t.border}`, display: "flex", flexDirection: "column", overflow: "hidden" }}>
        <div style={{ padding: "18px 20px 14px", borderBottom: `1px solid ${t.border}`, flexShrink: 0 }}>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <div style={{ width: 34, height: 34, borderRadius: 10, background: `linear-gradient(135deg, ${t.accent}25, ${t.accent}45)`, border: `1px solid ${t.accentBorder}`, display: "flex", alignItems: "center", justifyContent: "center", flexShrink: 0 }}>
              <BookOpen size={16} color={t.accent} />
            </div>
            <div>
              <div style={{ fontWeight: 800, fontSize: 15, color: t.text, letterSpacing: "-0.04em" }}>LOTUS</div>
              <div style={{ fontSize: 10, color: t.muted, fontWeight: 600, letterSpacing: "0.04em", textTransform: "uppercase" }}>Academic CRM</div>
            </div>
          </div>
        </div>

        <div style={{ padding: "10px", flex: 1, overflowY: "auto" }}>
          <div style={{ fontSize: 10, color: t.dim, fontWeight: 700, textTransform: "uppercase", letterSpacing: "0.1em", padding: "8px 10px 6px" }}>Menu</div>
          {navItems.map(({ id, label, Icon }) => {
            const active = nav === id;
            return (
              <button key={id} className="lotus-nav-btn" onClick={() => setNav(id)}
                style={{ width: "100%", display: "flex", alignItems: "center", gap: 9, padding: "9px 12px", borderRadius: 9, border: "none", cursor: "pointer", background: active ? t.accentBg : "transparent", color: active ? t.accent : t.muted, marginBottom: 2, textAlign: "left", fontWeight: active ? 700 : 500 }}>
                <Icon size={15} />
                <span style={{ fontSize: 13 }}>{label}</span>
                {active && <ChevronRight size={12} style={{ marginLeft: "auto", opacity: 0.6 }} />}
              </button>
            );
          })}
        </div>

        <div style={{ padding: "12px 10px", borderTop: `1px solid ${t.border}`, flexShrink: 0 }}>
          <div style={{ display: "flex", alignItems: "center", gap: 9, padding: "8px 12px", marginBottom: 4 }}>
            <Avatar name={user?.name} size={30} />
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ fontSize: 12, fontWeight: 700, color: t.text, whiteSpace: "nowrap", overflow: "hidden", textOverflow: "ellipsis" }}>{user?.name}</div>
              <div style={{ fontSize: 10, color: t.muted, textTransform: "capitalize" }}>{user?.role}</div>
            </div>
          </div>
          <button className="lotus-nav-btn" onClick={handleLogout}
            style={{ width: "100%", display: "flex", alignItems: "center", gap: 9, padding: "8px 12px", borderRadius: 9, border: "none", cursor: "pointer", background: "transparent", color: t.muted, textAlign: "left", fontWeight: 500 }}>
            <LogOut size={14} />
            <span style={{ fontSize: 13 }}>Sign out</span>
          </button>
        </div>
      </aside>

      {/* Main content — takes remaining width, never overflows */}
      <div style={{ flex: 1, minWidth: 0, display: "flex", flexDirection: "column", overflow: "hidden" }}>
        <header style={{ background: t.surface, borderBottom: `1px solid ${t.border}`, padding: "0 24px", height: 54, display: "flex", alignItems: "center", justifyContent: "space-between", flexShrink: 0 }}>
          <div style={{ display: "flex", alignItems: "center", gap: 6, fontSize: 13, minWidth: 0 }}>
            <span style={{ color: t.dim, fontWeight: 500, whiteSpace: "nowrap" }}>Dashboard</span>
            {nav !== "dashboard" && <><ChevronRight size={13} color={t.dim} /><span style={{ color: t.text, fontWeight: 600, textTransform: "capitalize", whiteSpace: "nowrap" }}>{navItems.find(n => n.id === nav)?.label}</span></>}
          </div>
          <div style={{ display: "flex", alignItems: "center", gap: 8, flexShrink: 0 }}>
            <ConnBadge connected={connected} t={t} />
            <button onClick={() => fetchAllData(sb)} disabled={loading}
              style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 8, padding: "5px 10px", color: t.muted, cursor: "pointer", display: "flex", alignItems: "center", gap: 5, fontSize: 12, fontWeight: 600 }}>
              {loading ? <LoadingSpinner size={12} color={t.accent} /> : <RefreshCw size={12} />} Refresh
            </button>
            <button onClick={() => setDark(d => !d)} style={{ background: t.card, border: `1px solid ${t.border}`, borderRadius: 8, padding: "5px 10px", color: t.muted, cursor: "pointer" }}>
              {dark ? <Sun size={14} /> : <Moon size={14} />}
            </button>
            <div style={{ fontSize: 11, color: t.dim, fontWeight: 500, whiteSpace: "nowrap" }}>
              {lastRefresh.toLocaleTimeString("en-IN", { hour: "2-digit", minute: "2-digit" })}
            </div>
          </div>
        </header>

        <main style={{ flex: 1, overflowY: "auto", overflowX: "hidden", padding: "24px" }}>
          {(pages[nav] || renderDashboard)()}
        </main>
      </div>
    </div>
  );
}
