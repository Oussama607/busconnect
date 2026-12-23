"use client"

import { useState, useEffect } from "react"
import { getStations, createStation, updateStation, deleteStation } from "../api/stations"
import { getLignes } from "../api/ligne"
import StationForm from "./StationForm"
import "../styles/StationsDashboard.css"
import Notification from '../app/components/Notification'

// Import des icônes MUI
import AddIcon from "@mui/icons-material/Add"
import SearchIcon from "@mui/icons-material/Search"
import RefreshIcon from "@mui/icons-material/Refresh"
import LocationOnIcon from "@mui/icons-material/LocationOn"
import CheckIcon from "@mui/icons-material/Check"
import CloseIcon from "@mui/icons-material/Close"
import WarningIcon from "@mui/icons-material/Warning"
import ArrowUpwardIcon from "@mui/icons-material/ArrowUpward"
import ArrowDownwardIcon from "@mui/icons-material/ArrowDownward"
import CheckCircleIcon from "@mui/icons-material/CheckCircle"
import CancelIcon from "@mui/icons-material/Cancel"
import EditIcon from "@mui/icons-material/Edit"
import DeleteIcon from "@mui/icons-material/Delete"
import ErrorIcon from "@mui/icons-material/Error"

const StationsDashboard = () => {
  const [stations, setStations] = useState([])
  const [filteredStations, setFilteredStations] = useState([])
  const [lignes, setLignes] = useState([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState(null)
  const [searchTerm, setSearchTerm] = useState("")
  const [statusFilter, setStatusFilter] = useState("all")
  const [openDialog, setOpenDialog] = useState(false)
  const [currentStation, setCurrentStation] = useState(null)
  const [page, setPage] = useState(1)
  const [sortConfig, setSortConfig] = useState({ key: "_id", direction: "asc" })
  const [rowsPerPage] = useState(5)
  const [notification, setNotification] = useState({ message: '', type: '', show: false })

  // Load data
  const loadData = async () => {
    try {
      setLoading(true)
      const [stationsData, lignesData] = await Promise.all([getStations(), getLignes()])
      setStations(stationsData)
      setFilteredStations(stationsData)
      setLignes(lignesData)
      setError(null)
    } catch (err) {
      setError("Erreur lors du chargement des données")
      console.error(err)
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    loadData()
  }, [])

  // Filter and sort stations
  useEffect(() => {
    let result = [...stations]

    // Apply search
    if (searchTerm) {
      result = result.filter(
        (station) =>
          station.nom.toLowerCase().includes(searchTerm.toLowerCase()) ||
          station.code.toLowerCase().includes(searchTerm.toLowerCase()) ||
          station.adresse.toLowerCase().includes(searchTerm.toLowerCase()),
      )
    }

    // Apply status filter
    if (statusFilter !== "all") {
      result = result.filter((station) => station.statut === statusFilter)
    }

    // Apply sorting
    result.sort((a, b) => {
      let aValue, bValue

      if (sortConfig.key === "latitude") {
        aValue = a.position?.coordinates?.[1] || 0
        bValue = b.position?.coordinates?.[1] || 0
      } else if (sortConfig.key === "longitude") {
        aValue = a.position?.coordinates?.[0] || 0
        bValue = b.position?.coordinates?.[0] || 0
      } else {
        aValue = a[sortConfig.key]
        bValue = b[sortConfig.key]
      }

      if (aValue < bValue) return sortConfig.direction === "asc" ? -1 : 1
      if (aValue > bValue) return sortConfig.direction === "asc" ? 1 : -1
      return 0
    })

    setFilteredStations(result)
  }, [stations, searchTerm, statusFilter, sortConfig])

  // Handlers
  const handleSearchChange = (event) => {
    setSearchTerm(event.target.value)
    setPage(1)
  }

  const handleStatusFilterChange = (event) => {
    setStatusFilter(event.target.value)
    setPage(1)
  }

  const handleOpenDialog = (station = null) => {
    // Coordonnées par défaut fixes
    const DEFAULT_COORDINATES = [10.09044349160255, 33.882972897667436] // [longitude, latitude]

    // Si nous éditons une station existante, créons une copie profonde
    // pour éviter des modifications accidentelles avant la sauvegarde
    const stationToEdit = station
      ? JSON.parse(JSON.stringify(station))
      : {
          nom: "",
          code: "",
          adresse: "",
          position: {
            type: "Point",
            coordinates: DEFAULT_COORDINATES, // Utiliser les coordonnées fixes
          },
          statut: "active",
          ligne_id: "",
        }

    setCurrentStation(stationToEdit)
    setOpenDialog(true)
  }

  const handleCloseDialog = () => {
    setOpenDialog(false)
    setCurrentStation(null)
  }

  const handleInputChange = (field) => (event) => {
    if (!currentStation) return

    const value = event.target.value

    if (field === "ligne_id") {
      setCurrentStation({
        ...currentStation,
        ligne_id: value,
      })
    } else if (field === "latitude" || field === "longitude") {
      const coordinates = [...(currentStation.position?.coordinates || [0, 0])]

      if (field === "latitude") {
        coordinates[1] = Number.parseFloat(value) || 0
      } else {
        coordinates[0] = Number.parseFloat(value) || 0
      }

      setCurrentStation({
        ...currentStation,
        position: {
          type: "Point",
          coordinates,
        },
      })
    } else if (field === "code") {
      setCurrentStation({
        ...currentStation,
        code: value,
      })
    } else {
      setCurrentStation({
        ...currentStation,
        [field]: value,
      })
    }
  }

  const handleMapPositionSelect = (coordinates) => {
    if (currentStation) {
      // La carte renvoie {lat, lng}, nous stockons [longitude, latitude]
      setCurrentStation({
        ...currentStation,
        position: {
          type: "Point",
          coordinates: [coordinates.lng, coordinates.lat],
        },
      })
    }
  }

  const showNotification = (message, type) => {
    setNotification({ message, type, show: true })
    setTimeout(() => {
      setNotification({ message: '', type: '', show: false })
    }, 3000)
  }

  const handleSaveStation = async () => {
    if (!currentStation) return

    try {
      setLoading(true)

      if (currentStation._id) {
        await updateStation(currentStation._id, currentStation)
        showNotification('Station mise à jour avec succès', 'success')
      } else {
        await createStation(currentStation)
        showNotification('Station créée avec succès', 'success')
      }

      await loadData()
      handleCloseDialog()
    } catch (err) {
      if (err.response?.data?.message) {
        setError(`Erreur: ${err.response.data.message}`)
      } else {
        setError("Erreur lors de l'enregistrement de la station")
      }
      showNotification(err.message || 'Une erreur est survenue', 'error')
    } finally {
      setLoading(false)
    }
  }

  const handleDeleteStation = async (stationId) => {
    if (window.confirm("Êtes-vous sûr de vouloir supprimer cette station ?")) {
      try {
        setLoading(true)
        await deleteStation(stationId)
        showNotification('Station supprimée avec succès', 'success')
        await loadData()
      } catch (err) {
        setError("Erreur lors de la suppression de la station")
        console.error('Erreur lors de la suppression de la station:', err)
        showNotification(err.message || 'Une erreur est survenue lors de la suppression', 'error')
      } finally {
        setLoading(false)
      }
    }
  }

  const handleSort = (key) => {
    setSortConfig((prevConfig) => ({
      key,
      direction: prevConfig.key === key && prevConfig.direction === "asc" ? "desc" : "asc",
    }))
  }

  // Calculate pagination
  const indexOfLastStation = page * rowsPerPage
  const indexOfFirstStation = indexOfLastStation - rowsPerPage
  const paginatedStations = filteredStations.slice(indexOfFirstStation, indexOfLastStation)
  const pageCount = Math.ceil(filteredStations.length / rowsPerPage)

  // Render loading state
  if (loading && stations.length === 0) {
    return (
      <div className="dashboard-container">
        <div className="loading-spinner"></div>
      </div>
    )
  }

  // Fonction pour rendre l'icône de statut
  const renderStatusIcon = (status) => {
    switch (status) {
      case "active":
        return <CheckCircleIcon />
      case "inactive":
        return <CancelIcon />
      case "en maintenance":
        return <WarningIcon />
      default:
        return <WarningIcon />
    }
  }

  return (
    <div className="dashboard-container">
      <Notification 
        message={notification.message}
        type={notification.type}
        onClose={() => setNotification({ message: '', type: '', show: false })}
      />
      {/* Header */}
      <div className="dashboard-header">
        <div className="dashboard-title">
          <h1>Gestion des Stations</h1>
          <p>Gérez les stations de votre réseau de transport</p>
        </div>
        <button className="add-button" onClick={() => handleOpenDialog()}>
          <AddIcon />
          Ajouter une Station
        </button>
      </div>

      {/* Error message */}
      {error && (
        <div className="error-message">
          <ErrorIcon />
          {error}
        </div>
      )}

      {/* Statistics Cards */}
      <div className="stats-container">
        <div className="stat-card">
          <div className="stat-icon">
            <LocationOnIcon />
          </div>
          <div>
            <p className="stat-number">{stations.length}</p>
            <p className="stat-label">Total Stations</p>
          </div>
        </div>
        <div className="stat-card" style={{ borderLeft: "4px solid var(--success-color)" }}>
          <div className="stat-icon" style={{ backgroundColor: "var(--success-color)" }}>
            <CheckIcon />
          </div>
          <div>
            <p className="stat-number">{stations.filter((s) => s.statut === "active").length}</p>
            <p className="stat-label">Stations Actives</p>
          </div>
        </div>
        <div className="stat-card" style={{ borderLeft: "4px solid var(--danger-color)" }}>
          <div className="stat-icon" style={{ backgroundColor: "var(--danger-color)" }}>
            <CloseIcon />
          </div>
          <div>
            <p className="stat-number">{stations.filter((s) => s.statut === "inactive").length}</p>
            <p className="stat-label">Stations Inactives</p>
          </div>
        </div>
        <div className="stat-card" style={{ borderLeft: "4px solid var(--warning-color)" }}>
          <div className="stat-icon" style={{ backgroundColor: "var(--warning-color)" }}>
            <WarningIcon />
          </div>
          <div>
            <p className="stat-number">{stations.filter((s) => s.statut === "en maintenance").length}</p>
            <p className="stat-label">En Maintenance</p>
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="filters-container">
        <div className="filters-left">
          <div className="search-box">
            <SearchIcon className="search-icon" />
            <input
              type="text"
              placeholder="Rechercher une station..."
              value={searchTerm}
              onChange={handleSearchChange}
            />
          </div>
          <div className="filter-group">
            <label>Statut:</label>
            <div className="dropdown">
              <select value={statusFilter} onChange={handleStatusFilterChange}>
                <option value="all">Tous les statuts</option>
                <option value="active">Active</option>
                <option value="inactive">Inactive</option>
                <option value="en maintenance">En maintenance</option>
              </select>
            </div>
          </div>
        </div>
        <div className="filters-right">
          <button className="refresh-button" onClick={loadData}>
            <RefreshIcon className="refresh-icon" />
            Actualiser
          </button>
        </div>
      </div>

      {/* Loading spinner */}
      {loading && stations.length > 0 && <div className="loading-spinner"></div>}

      {/* Table */}
      <div className="table-container">
        <table className="data-table">
          <thead>
            <tr>
              <th onClick={() => handleSort("nom")}>
                Nom
                {sortConfig.key === "nom" &&
                  (sortConfig.direction === "asc" ? <ArrowUpwardIcon /> : <ArrowDownwardIcon />)}
              </th>
              <th onClick={() => handleSort("code")}>
                Code
                {sortConfig.key === "code" &&
                  (sortConfig.direction === "asc" ? <ArrowUpwardIcon /> : <ArrowDownwardIcon />)}
              </th>
              <th>Adresse</th>
              <th>Ligne</th>
              <th>Coordonnées</th>
              <th onClick={() => handleSort("statut")}>
                Statut
                {sortConfig.key === "statut" &&
                  (sortConfig.direction === "asc" ? <ArrowUpwardIcon /> : <ArrowDownwardIcon />)}
              </th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {paginatedStations.length > 0 ? (
              paginatedStations.map((station) => (
                <tr key={station._id}>
                  <td>
                    <div className="station-info">{station.nom}</div>
                  </td>
                  <td>
                    <div className="station-code">{station.code}</div>
                  </td>
                  <td>{station.adresse}</td>
                  <td>
                    <span className="ligne-badge">{lignes.find((l) => l._id === station.ligne_id)?.nom || "N/A"}</span>
                  </td>
                  <td>
                    <div className="coordinates-display">
                      <span className="coordinates-value">
                        {station.position?.coordinates?.[1]?.toFixed(6) || "0.000000"},
                        {station.position?.coordinates?.[0]?.toFixed(6) || "0.000000"}
                      </span>
                    </div>
                  </td>
                  <td className="text-center">
                    <span className={`status-icon ${station.statut.replace(" ", "-")}`}>
                      {renderStatusIcon(station.statut)}
                    </span>
                  </td>
                  <td>
                    <div className="actions-cell">
                      <button
                        className="action-button edit"
                        onClick={() => handleOpenDialog(station)}
                        title="Modifier cette station"
                      >
                        <EditIcon />
                      </button>
                      <button
                        className="action-button delete"
                        onClick={() => handleDeleteStation(station._id)}
                        title="Supprimer cette station"
                      >
                        <DeleteIcon />
                      </button>
                    </div>
                  </td>
                </tr>
              ))
            ) : (
              <tr>
                <td colSpan="7" className="no-data-message">
                  Aucune station trouvée
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>

      {/* Pagination */}
      {paginatedStations.length > 0 && (
        <div className="pagination">
          {Array.from({ length: pageCount }, (_, i) => i + 1).map((num) => (
            <button
              key={num}
              className={`pagination-button ${page === num ? "active" : ""}`}
              onClick={() => setPage(num)}
            >
              {num}
            </button>
          ))}
        </div>
      )}

      {/* Station Form Modal */}
      {openDialog && currentStation && (
        <StationForm
          open={openDialog}
          onClose={handleCloseDialog}
          currentStation={currentStation}
          onInputChange={handleInputChange}
          onSave={handleSaveStation}
          lignes={lignes}
          onMapPositionSelect={handleMapPositionSelect}
        />
      )}
    </div>
  )
}

export default StationsDashboard
