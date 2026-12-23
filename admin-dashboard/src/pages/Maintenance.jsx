"use client"

import { useState, useEffect } from "react"
import {
  Box,
  Typography,
  Grid,
  Card,
  CardContent,
  Button,
  Tabs,
  Tab,
  Table,
  TableBody,
  TableCell,
  TableContainer,
  TableHead,
  TableRow,
  Paper,
  Chip,
  IconButton,
  TextField,
  MenuItem,
  FormControl,
  InputLabel,
  Select,
  Dialog,
  DialogActions,
  DialogContent,
  DialogContentText,
  DialogTitle,
  CircularProgress,
  Alert,
} from "@mui/material"
import {
  DirectionsBus,
  LocationOn,
  CalendarToday,
  Person,
  Check,
  Warning,
  Error,
  Add,
  Edit,
  Delete,
  Refresh,
  Search,
  FilterList,
} from "@mui/icons-material"
import { styled } from "@mui/material/styles"
import { getMaintenances, createMaintenance, updateMaintenance, deleteMaintenance } from '../api/maintenance'
import Notification from '../app/components/Notification'

// Composants stylisés
const StyledCard = styled(Card)(({ theme }) => ({
  height: "100%",
  transition: "transform 0.3s, box-shadow 0.3s",
  borderRadius: "16px",
  overflow: "hidden",
  "&:hover": {
    transform: "translateY(-5px)",
    boxShadow: theme.shadows[10],
  },
}))

const StatusChip = styled(Chip)(({ status, theme }) => {
  const colors = {
    completed: {
      bg: theme.palette.success.light,
      color: theme.palette.success.dark,
    },
    pending: {
      bg: theme.palette.warning.light,
      color: theme.palette.warning.dark,
    },
    urgent: {
      bg: theme.palette.error.light,
      color: theme.palette.error.dark,
    },
    scheduled: {
      bg: theme.palette.info.light,
      color: theme.palette.info.dark,
    },
  }

  const statusColor = colors[status] || colors.pending

  return {
    backgroundColor: statusColor.bg,
    color: statusColor.color,
    fontWeight: "bold",
    "& .MuiChip-icon": {
      color: statusColor.color,
    },
  }
})

// Données fictives pour la démonstration
const maintenanceData = [
  {
    id: 1,
    type: "bus",
    assetId: "BUS-001",
    description: "Changement des freins",
    status: "completed",
    scheduledDate: "2023-05-10",
    completedDate: "2023-05-10",
    assignedTo: "Jean Dupont",
    priority: "high",
  },
  {
    id: 2,
    type: "bus",
    assetId: "BUS-003",
    description: "Révision moteur",
    status: "pending",
    scheduledDate: "2023-05-15",
    completedDate: null,
    assignedTo: "Pierre Martin",
    priority: "medium",
  },
  {
    id: 3,
    type: "station",
    assetId: "STATION-002",
    description: "Réparation borne de paiement",
    status: "urgent",
    scheduledDate: "2023-05-12",
    completedDate: null,
    assignedTo: "Sophie Leclerc",
    priority: "high",
  },
  {
    id: 4,
    type: "bus",
    assetId: "BUS-007",
    description: "Changement des pneus",
    status: "scheduled",
    scheduledDate: "2023-05-20",
    completedDate: null,
    assignedTo: "Marc Dubois",
    priority: "low",
  },
  {
    id: 5,
    type: "station",
    assetId: "STATION-005",
    description: "Maintenance des écrans d'information",
    status: "scheduled",
    scheduledDate: "2023-05-18",
    completedDate: null,
    assignedTo: "Julie Moreau",
    priority: "medium",
  },
]

const MaintenanceDashboard = () => {
  const [tabValue, setTabValue] = useState(0)
  const [maintenances, setMaintenances] = useState(maintenanceData)
  const [filteredMaintenances, setFilteredMaintenances] = useState(maintenanceData)
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState(null)
  const [openDialog, setOpenDialog] = useState(false)
  const [currentMaintenance, setCurrentMaintenance] = useState(null)
  const [filters, setFilters] = useState({
    status: "",
    type: "",
    priority: "",
    search: "",
  })
  const [notification, setNotification] = useState({ message: '', type: '', show: false })

  // Simuler le chargement des données
  useEffect(() => {
    setLoading(true)
    // Simuler un appel API
    setTimeout(() => {
      setMaintenances(maintenanceData)
      setFilteredMaintenances(maintenanceData)
      setLoading(false)
    }, 1000)
  }, [])

  // Filtrer les données lorsque les filtres changent
  useEffect(() => {
    const filtered = maintenances.filter((maintenance) => {
      const matchesStatus = filters.status ? maintenance.status === filters.status : true
      const matchesType = filters.type ? maintenance.type === filters.type : true
      const matchesPriority = filters.priority ? maintenance.priority === filters.priority : true
      const matchesSearch = filters.search
        ? maintenance.description.toLowerCase().includes(filters.search.toLowerCase()) ||
          maintenance.assetId.toLowerCase().includes(filters.search.toLowerCase()) ||
          maintenance.assignedTo.toLowerCase().includes(filters.search.toLowerCase())
        : true

      return matchesStatus && matchesType && matchesPriority && matchesSearch
    })

    setFilteredMaintenances(filtered)
  }, [filters, maintenances])

  const handleTabChange = (event, newValue) => {
    setTabValue(newValue)
  }

  const handleFilterChange = (event) => {
    const { name, value } = event.target
    setFilters((prev) => ({
      ...prev,
      [name]: value,
    }))
  }

  const handleSearchChange = (event) => {
    setFilters((prev) => ({
      ...prev,
      search: event.target.value,
    }))
  }

  const handleOpenDialog = (maintenance = null) => {
    setCurrentMaintenance(maintenance)
    setOpenDialog(true)
  }

  const handleCloseDialog = () => {
    setOpenDialog(false)
    setCurrentMaintenance(null)
  }

  const handleRefresh = () => {
    setLoading(true)
    // Simuler un appel API
    setTimeout(() => {
      setMaintenances(maintenanceData)
      setFilteredMaintenances(maintenanceData)
      setLoading(false)
    }, 1000)
  }

  const getStatusIcon = (status) => {
    switch (status) {
      case "completed":
        return <Check />
      case "pending":
        return <Warning />
      case "urgent":
        return <Error />
      case "scheduled":
        return <CalendarToday />
      default:
        return null
    }
  }

  const getTypeIcon = (type) => {
    switch (type) {
      case "bus":
        return <DirectionsBus />
      case "station":
        return <LocationOn />
      default:
        return null
    }
  }

  const showNotification = (message, type) => {
    setNotification({ message, type, show: true })
    setTimeout(() => {
      setNotification({ message: '', type: '', show: false })
    }, 3000)
  }

  const handleSubmit = async (e) => {
    e.preventDefault()
    setLoading(true)

    try {
      if (currentMaintenance?._id) {
        await updateMaintenance(currentMaintenance._id, formData)
        showNotification('Maintenance mise à jour avec succès', 'success')
      } else {
        await createMaintenance(formData)
        showNotification('Maintenance créée avec succès', 'success')
      }

      await fetchData()
      handleCloseDialog()
    } catch (err) {
      console.error('Erreur lors de la sauvegarde de la maintenance:', err)
      showNotification(err.message || 'Une erreur est survenue', 'error')
    } finally {
      setLoading(false)
    }
  }

  const handleDelete = async (id) => {
    if (window.confirm('Êtes-vous sûr de vouloir supprimer cette maintenance ?')) {
      try {
        await deleteMaintenance(id)
        showNotification('Maintenance supprimée avec succès', 'success')
        await fetchData()
      } catch (err) {
        console.error('Erreur lors de la suppression de la maintenance:', err)
        showNotification(err.message || 'Une erreur est survenue lors de la suppression', 'error')
      }
    }
  }

  if (loading) {
    return (
      <Box sx={{ display: "flex", justifyContent: "center", alignItems: "center", height: "80vh" }}>
        <CircularProgress size={60} thickness={4} />
      </Box>
    )
  }

  if (error) {
    return (
      <Box sx={{ p: 3 }}>
        <Alert severity="error" sx={{ mb: 2 }}>
          {error}
        </Alert>
        <Button variant="contained" startIcon={<Refresh />} onClick={handleRefresh}>
          Réessayer
        </Button>
      </Box>
    )
  }

  return (
    <>
      <Notification 
        message={notification.message}
        type={notification.type}
        onClose={() => setNotification({ message: '', type: '', show: false })}
      />
      <Box sx={{ p: 3 }}>
        <Typography variant="h4" sx={{ mb: 3 }}>
          Gestion de la Maintenance
        </Typography>

        {/* Statistiques */}
        <Grid container spacing={3} sx={{ mb: 4 }}>
          <Grid item xs={12} sm={6} md={3}>
            <StyledCard>
              <CardContent>
                <Box sx={{ display: "flex", alignItems: "center", mb: 2 }}>
                  <Box
                    sx={{
                      bgcolor: "success.light",
                      color: "success.dark",
                      p: 1,
                      borderRadius: 2,
                      mr: 2,
                    }}
                  >
                    <Check fontSize="large" />
                  </Box>
                  <Typography variant="h6">Complétées</Typography>
                </Box>
                <Typography variant="h3" sx={{ fontWeight: "bold" }}>
                  {maintenances.filter((m) => m.status === "completed").length}
                </Typography>
              </CardContent>
            </StyledCard>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <StyledCard>
              <CardContent>
                <Box sx={{ display: "flex", alignItems: "center", mb: 2 }}>
                  <Box
                    sx={{
                      bgcolor: "warning.light",
                      color: "warning.dark",
                      p: 1,
                      borderRadius: 2,
                      mr: 2,
                    }}
                  >
                    <Warning fontSize="large" />
                  </Box>
                  <Typography variant="h6">En attente</Typography>
                </Box>
                <Typography variant="h3" sx={{ fontWeight: "bold" }}>
                  {maintenances.filter((m) => m.status === "pending").length}
                </Typography>
              </CardContent>
            </StyledCard>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <StyledCard>
              <CardContent>
                <Box sx={{ display: "flex", alignItems: "center", mb: 2 }}>
                  <Box
                    sx={{
                      bgcolor: "error.light",
                      color: "error.dark",
                      p: 1,
                      borderRadius: 2,
                      mr: 2,
                    }}
                  >
                    <Error fontSize="large" />
                  </Box>
                  <Typography variant="h6">Urgentes</Typography>
                </Box>
                <Typography variant="h3" sx={{ fontWeight: "bold" }}>
                  {maintenances.filter((m) => m.status === "urgent").length}
                </Typography>
              </CardContent>
            </StyledCard>
          </Grid>

          <Grid item xs={12} sm={6} md={3}>
            <StyledCard>
              <CardContent>
                <Box sx={{ display: "flex", alignItems: "center", mb: 2 }}>
                  <Box
                    sx={{
                      bgcolor: "info.light",
                      color: "info.dark",
                      p: 1,
                      borderRadius: 2,
                      mr: 2,
                    }}
                  >
                    <CalendarToday fontSize="large" />
                  </Box>
                  <Typography variant="h6">Planifiées</Typography>
                </Box>
                <Typography variant="h3" sx={{ fontWeight: "bold" }}>
                  {maintenances.filter((m) => m.status === "scheduled").length}
                </Typography>
              </CardContent>
            </StyledCard>
          </Grid>
        </Grid>

        {/* Filtres et recherche */}
        <Paper sx={{ p: 2, mb: 3, borderRadius: 2 }}>
          <Grid container spacing={2} alignItems="center">
            <Grid item xs={12} md={3}>
              <TextField
                fullWidth
                variant="outlined"
                placeholder="Rechercher..."
                value={filters.search}
                onChange={handleSearchChange}
                InputProps={{
                  startAdornment: <Search sx={{ color: "text.secondary", mr: 1 }} />,
                }}
              />
            </Grid>

            <Grid item xs={12} md={2}>
              <FormControl fullWidth variant="outlined">
                <InputLabel>Statut</InputLabel>
                <Select name="status" value={filters.status} onChange={handleFilterChange} label="Statut">
                  <MenuItem value="">Tous</MenuItem>
                  <MenuItem value="completed">Complétés</MenuItem>
                  <MenuItem value="pending">En attente</MenuItem>
                  <MenuItem value="urgent">Urgents</MenuItem>
                  <MenuItem value="scheduled">Planifiés</MenuItem>
                </Select>
              </FormControl>
            </Grid>

            <Grid item xs={12} md={2}>
              <FormControl fullWidth variant="outlined">
                <InputLabel>Type</InputLabel>
                <Select name="type" value={filters.type} onChange={handleFilterChange} label="Type">
                  <MenuItem value="">Tous</MenuItem>
                  <MenuItem value="bus">Bus</MenuItem>
                  <MenuItem value="station">Station</MenuItem>
                </Select>
              </FormControl>
            </Grid>

            <Grid item xs={12} md={2}>
              <FormControl fullWidth variant="outlined">
                <InputLabel>Priorité</InputLabel>
                <Select name="priority" value={filters.priority} onChange={handleFilterChange} label="Priorité">
                  <MenuItem value="">Toutes</MenuItem>
                  <MenuItem value="high">Haute</MenuItem>
                  <MenuItem value="medium">Moyenne</MenuItem>
                  <MenuItem value="low">Basse</MenuItem>
                </Select>
              </FormControl>
            </Grid>

            <Grid item xs={6} md={1.5}>
              <Button
                fullWidth
                variant="outlined"
                startIcon={<FilterList />}
                onClick={() => setFilters({ status: "", type: "", priority: "", search: "" })}
              >
                Réinitialiser
              </Button>
            </Grid>

            <Grid item xs={6} md={1.5}>
              <Button
                fullWidth
                variant="contained"
                color="primary"
                startIcon={<Add />}
                onClick={() => handleOpenDialog()}
              >
                Ajouter
              </Button>
            </Grid>
          </Grid>
        </Paper>

        {/* Onglets */}
        <Box sx={{ mb: 3 }}>
          <Tabs
            value={tabValue}
            onChange={handleTabChange}
            variant="scrollable"
            scrollButtons="auto"
            sx={{
              borderBottom: 1,
              borderColor: "divider",
              "& .MuiTab-root": {
                minWidth: 120,
              },
            }}
          >
            <Tab label="Toutes" />
            <Tab label="Bus" />
            <Tab label="Stations" />
            <Tab label="Urgentes" />
            <Tab label="Planifiées" />
          </Tabs>
        </Box>

        {/* Tableau des maintenances */}
        <TableContainer component={Paper} sx={{ borderRadius: 2, mb: 3 }}>
          <Table>
            <TableHead>
              <TableRow sx={{ bgcolor: "background.default" }}>
                <TableCell>ID</TableCell>
                <TableCell>Type</TableCell>
                <TableCell>Description</TableCell>
                <TableCell>Statut</TableCell>
                <TableCell>Date planifiée</TableCell>
                <TableCell>Assigné à</TableCell>
                <TableCell>Priorité</TableCell>
                <TableCell align="right">Actions</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {filteredMaintenances.length > 0 ? (
                filteredMaintenances
                  .filter((maintenance) => {
                    if (tabValue === 0) return true
                    if (tabValue === 1) return maintenance.type === "bus"
                    if (tabValue === 2) return maintenance.type === "station"
                    if (tabValue === 3) return maintenance.status === "urgent"
                    if (tabValue === 4) return maintenance.status === "scheduled"
                    return true
                  })
                  .map((maintenance) => (
                    <TableRow key={maintenance.id} hover>
                      <TableCell>{maintenance.assetId}</TableCell>
                      <TableCell>
                        <Box sx={{ display: "flex", alignItems: "center" }}>
                          {getTypeIcon(maintenance.type)}
                          <Typography sx={{ ml: 1 }}>{maintenance.type === "bus" ? "Bus" : "Station"}</Typography>
                        </Box>
                      </TableCell>
                      <TableCell>{maintenance.description}</TableCell>
                      <TableCell>
                        <StatusChip
                          status={maintenance.status}
                          label={
                            maintenance.status === "completed"
                              ? "Complété"
                              : maintenance.status === "pending"
                                ? "En attente"
                                : maintenance.status === "urgent"
                                  ? "Urgent"
                                  : "Planifié"
                          }
                          icon={getStatusIcon(maintenance.status)}
                        />
                      </TableCell>
                      <TableCell>{maintenance.scheduledDate}</TableCell>
                      <TableCell>
                        <Box sx={{ display: "flex", alignItems: "center" }}>
                          <Person sx={{ mr: 1, fontSize: 20 }} />
                          {maintenance.assignedTo}
                        </Box>
                      </TableCell>
                      <TableCell>
                        <Chip
                          label={
                            maintenance.priority === "high"
                              ? "Haute"
                              : maintenance.priority === "medium"
                                ? "Moyenne"
                                : "Basse"
                          }
                          color={
                            maintenance.priority === "high"
                              ? "error"
                              : maintenance.priority === "medium"
                                ? "warning"
                                : "success"
                          }
                          size="small"
                        />
                      </TableCell>
                      <TableCell align="right">
                        <IconButton color="primary" size="small" onClick={() => handleOpenDialog(maintenance)}>
                          <Edit />
                        </IconButton>
                        <IconButton color="error" size="small" onClick={() => handleDelete(maintenance.id)}>
                          <Delete />
                        </IconButton>
                      </TableCell>
                    </TableRow>
                  ))
              ) : (
                <TableRow>
                  <TableCell colSpan={8} align="center" sx={{ py: 3 }}>
                    <Typography variant="body1" color="text.secondary">
                      Aucune maintenance trouvée
                    </Typography>
                  </TableCell>
                </TableRow>
              )}
            </TableBody>
          </Table>
        </TableContainer>

        {/* Dialogue d'ajout/modification */}
        <Dialog open={openDialog} onClose={handleCloseDialog} maxWidth="md" fullWidth>
          <DialogTitle>{currentMaintenance ? "Modifier la maintenance" : "Ajouter une nouvelle maintenance"}</DialogTitle>
          <DialogContent>
            <DialogContentText sx={{ mb: 2 }}>
              {currentMaintenance
                ? "Modifiez les détails de la maintenance ci-dessous."
                : "Remplissez les détails de la nouvelle maintenance ci-dessous."}
            </DialogContentText>

            <Grid container spacing={2}>
              <Grid item xs={12} md={6}>
                <FormControl fullWidth sx={{ mb: 2 }}>
                  <InputLabel>Type</InputLabel>
                  <Select label="Type" defaultValue={currentMaintenance?.type || "bus"}>
                    <MenuItem value="bus">Bus</MenuItem>
                    <MenuItem value="station">Station</MenuItem>
                  </Select>
                </FormControl>
              </Grid>

              <Grid item xs={12} md={6}>
                <TextField
                  fullWidth
                  label="ID de l'actif"
                  defaultValue={currentMaintenance?.assetId || ""}
                  sx={{ mb: 2 }}
                />
              </Grid>

              <Grid item xs={12}>
                <TextField
                  fullWidth
                  label="Description"
                  multiline
                  rows={3}
                  defaultValue={currentMaintenance?.description || ""}
                  sx={{ mb: 2 }}
                />
              </Grid>

              <Grid item xs={12} md={6}>
                <FormControl fullWidth sx={{ mb: 2 }}>
                  <InputLabel>Statut</InputLabel>
                  <Select label="Statut" defaultValue={currentMaintenance?.status || "scheduled"}>
                    <MenuItem value="completed">Complété</MenuItem>
                    <MenuItem value="pending">En attente</MenuItem>
                    <MenuItem value="urgent">Urgent</MenuItem>
                    <MenuItem value="scheduled">Planifié</MenuItem>
                  </Select>
                </FormControl>
              </Grid>

              <Grid item xs={12} md={6}>
                <FormControl fullWidth sx={{ mb: 2 }}>
                  <InputLabel>Priorité</InputLabel>
                  <Select label="Priorité" defaultValue={currentMaintenance?.priority || "medium"}>
                    <MenuItem value="high">Haute</MenuItem>
                    <MenuItem value="medium">Moyenne</MenuItem>
                    <MenuItem value="low">Basse</MenuItem>
                  </Select>
                </FormControl>
              </Grid>

              <Grid item xs={12} md={6}>
                <TextField
                  fullWidth
                  label="Date planifiée"
                  type="date"
                  defaultValue={currentMaintenance?.scheduledDate || new Date().toISOString().split("T")[0]}
                  InputLabelProps={{ shrink: true }}
                  sx={{ mb: 2 }}
                />
              </Grid>

              <Grid item xs={12} md={6}>
                <TextField
                  fullWidth
                  label="Assigné à"
                  defaultValue={currentMaintenance?.assignedTo || ""}
                  sx={{ mb: 2 }}
                />
              </Grid>
            </Grid>
          </DialogContent>
          <DialogActions>
            <Button onClick={handleCloseDialog} color="inherit">
              Annuler
            </Button>
            <Button variant="contained" color="primary" onClick={handleSubmit}>
              {currentMaintenance ? "Mettre à jour" : "Ajouter"}
            </Button>
          </DialogActions>
        </Dialog>
      </Box>
    </>
  )
}

export default MaintenanceDashboard
