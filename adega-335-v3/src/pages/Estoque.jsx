import { useEffect, useMemo, useState, useCallback } from 'react'
import { rpc } from '../supabase.js'
import { dataHora, mensagemErro } from '../lib/formato.js'
import { useAuth } from '../auth.jsx'
import { useToast, Toast, Modal } from './comum.jsx'

const TIPOS = {
  entrada: 'Entrada (chegou mercadoria)',
  saida: 'Saída (perda, consumo, avaria)',
  ajuste: 'Ajuste (contagem real)',
}
const ROTULO = { cadastro: 'Cadastro', entrada: 'Entrada', saida: 'Saída', ajuste: 'Ajuste', venda: 'Venda' }

// Situação de cada produto: sem estoque, abaixo do mínimo ou ok
function situacao(p) {
  if (p.estoque <= 0) return 'zerado'
  if (p.estoque_minimo > 0 && p.estoque <= p.estoque_minimo) return 'baixo'
  return 'ok'
}

export default function Estoque() {
  const { ehDono } = useAuth()
  const [aba, setAba] = useState('atual')
  const [produtos, setProdutos] = useState(null)
  const [movs, setMovs] = useState(null)
  const [busca, setBusca] = useState('')
  const [cat, setCat] = useState('')
  const [filtro, setFiltro] = useState('todos')
  const [mov, setMov] = useState(null)
  const [toast, mostrar] = useToast()

  const carregar = useCallback(async () => {
    try {
      const [p, m] = await Promise.all([rpc('produtos_gestao'), rpc('historico_estoque', { p_limite: 100 })])
      setProdutos(p.filter((x) => x.ativo && !x.eh_combo)); setMovs(m)
    } catch (e) { mostrar(mensagemErro(e)) }
  }, [mostrar])
  useEffect(() => { carregar() }, [carregar])

  const lista = produtos || []
  const categorias = useMemo(() => [...new Set(lista.map((p) => p.categoria))].sort(), [lista])
  const conta = useMemo(() => ({
    todos: lista.length,
    zerado: lista.filter((p) => situacao(p) === 'zerado').length,
    baixo: lista.filter((p) => situacao(p) === 'baixo').length,
  }), [lista])
  const filtrada = lista.filter((p) =>
    (filtro === 'todos' || situacao(p) === filtro) && (!cat || p.categoria === cat) &&
    (!busca || p.nome.toLowerCase().includes(busca.toLowerCase()) || (p.codigo_barras || '').includes(busca) || (p.codigo_interno || '').toLowerCase().includes(busca.toLowerCase())))

  return (
    <>
      <div className="topo">
        <div><h1>Estoque</h1><p className="sub">Toda mudança fica registrada com quem fez.</p></div>
        <div className="abas">
          <button className={aba === 'atual' ? 'ativa' : ''} onClick={() => setAba('atual')}>Estoque atual</button>
          <button className={aba === 'historico' ? 'ativa' : ''} onClick={() => setAba('historico')}>Histórico</button>
        </div>
      </div>

      {aba === 'atual' && <>
        <div className="resumo-estoque">
          {[['todos', 'Todos os produtos', ''], ['zerado', 'Sem estoque', 'perigo'], ['baixo', 'Abaixo do mínimo', 'aviso']].map(([k, l, cor]) => (
            <button key={k} className={`card kpi filtro-kpi ${filtro === k ? 'ativa' : ''}`} onClick={() => setFiltro(k)}>
              <span>{l}</span><b className={cor}>{conta[k]}</b>
            </button>
          ))}
        </div>
        <div className="filtros">
          <input placeholder="Buscar por nome ou código" value={busca} onChange={(e) => setBusca(e.target.value)} />
          <select value={cat} onChange={(e) => setCat(e.target.value)}>
            <option value="">Todas as categorias</option>{categorias.map((c) => <option key={c}>{c}</option>)}
          </select>
        </div>
        <div className="card rolagem">
          <table className="tabela">
            <thead><tr><th>Produto</th><th>Categoria</th><th className="num">Estoque</th><th className="num">Mínimo</th><th></th></tr></thead>
            <tbody>
              {filtrada.map((p) => {
                const s = situacao(p)
                return (
                  <tr key={p.id}>
                    <td><b>{p.nome}</b>{p.codigo_interno && <div className="mini">Interno: {p.codigo_interno}</div>}</td>
                    <td>{p.categoria}</td>
                    <td className="num"><span className={`pilula ${s === 'zerado' ? 'perigo' : s === 'baixo' ? 'aviso' : 'ok'}`}>{p.estoque} un.</span></td>
                    <td className="num mini">{p.estoque_minimo || '—'}</td>
                    <td className="acoes">
                      <button className="btn pequeno" onClick={() => setMov({ produto: p, tipo: 'entrada' })}>+ Entrada</button>
                      {ehDono && <button className="btn claro pequeno" onClick={() => setMov({ produto: p, tipo: 'ajuste' })}>Ajustar</button>}
                    </td>
                  </tr>
                )
              })}
              {produtos && !filtrada.length && <tr><td colSpan="5" className="vazio">Nenhum produto neste filtro.</td></tr>}
              {!produtos && <tr><td colSpan="5" className="vazio">Carregando…</td></tr>}
            </tbody>
          </table>
        </div>
      </>}

      {aba === 'historico' && (
        <div className="card rolagem">
          <table className="tabela">
            <thead><tr><th>Quando</th><th>Produto</th><th>Tipo</th><th className="num">Qtd.</th><th className="num">Ficou</th><th>Motivo</th><th>Por</th></tr></thead>
            <tbody>{(movs || []).map((m) => (
              <tr key={m.id}><td>{dataHora(m.criado_em)}</td><td>{m.produto}</td><td>{ROTULO[m.tipo]}</td>
                <td className={`num ${m.quantidade < 0 ? 'perigo' : 'ok'}`}>{m.quantidade > 0 ? '+' : ''}{m.quantidade}</td><td className="num">{m.estoque_depois}</td>
                <td className="quebra">{m.motivo || '—'}</td><td>{m.usuario || '—'}</td></tr>
            ))}
            {movs && !movs.length && <tr><td colSpan="7" className="vazio">Nenhuma movimentação ainda.</td></tr>}</tbody>
          </table>
        </div>
      )}

      {mov && <Movimentar inicial={mov} ehDono={ehDono} aoFechar={() => setMov(null)} mostrar={mostrar}
        aoSalvar={(msg) => { setMov(null); mostrar(msg); carregar() }} />}
      <Toast texto={toast} />
    </>
  )
}

function Movimentar({ inicial, ehDono, aoFechar, aoSalvar, mostrar }) {
  const p = inicial.produto
  const [tipo, setTipo] = useState(inicial.tipo)
  const [qtd, setQtd] = useState('')
  const [motivo, setMotivo] = useState('')
  const [salvando, setSalvando] = useState(false)
  const q = parseInt(qtd)
  const depois = !Number.isInteger(q) ? null : tipo === 'entrada' ? p.estoque + q : tipo === 'saida' ? p.estoque - q : q

  async function salvar(e) {
    e.preventDefault()
    if (!Number.isInteger(q) || q < 0 || (tipo !== 'ajuste' && q === 0)) return mostrar('Informe uma quantidade válida.')
    setSalvando(true)
    try {
      const novo = await rpc('movimentar_estoque', { p_produto: p.id, p_tipo: tipo, p_quantidade: q, p_motivo: motivo || null })
      aoSalvar(`${p.nome}: estoque agora é ${novo}`)
    } catch (err) { mostrar(mensagemErro(err)) } finally { setSalvando(false) }
  }

  return (
    <Modal titulo={p.nome} aoFechar={aoFechar}>
      <form onSubmit={salvar} className="form">
        <p className="largo">Estoque atual: <b>{p.estoque} un.</b></p>
        {ehDono ? (
          <label className="largo">Tipo<select value={tipo} onChange={(e) => setTipo(e.target.value)}>
            {Object.entries(TIPOS).map(([k, l]) => <option key={k} value={k}>{l}</option>)}
          </select></label>
        ) : <p className="largo mini">Entrada de mercadoria. Saída e ajuste são feitos pelo proprietário.</p>}
        <label>{tipo === 'ajuste' ? 'Quantidade contada' : 'Quantidade'}<input autoFocus type="number" min="0" inputMode="numeric" value={qtd} onChange={(e) => setQtd(e.target.value)} /></label>
        <label>Motivo<input value={motivo} onChange={(e) => setMotivo(e.target.value)} placeholder={tipo === 'entrada' ? 'Ex.: compra do fornecedor' : 'Ex.: contagem do mês'} /></label>
        {depois !== null && <p className={`largo ${depois < 0 ? 'perigo' : ''}`}>Vai ficar com <b>{depois} un.</b></p>}
        <div className="largo salvar-fixo"><button className="btn grande verde" disabled={salvando}>{salvando ? 'Registrando…' : 'Registrar'}</button></div>
      </form>
    </Modal>
  )
}
