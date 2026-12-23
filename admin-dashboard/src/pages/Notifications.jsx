"use client"

import { useState, useEffect, useMemo } from "react"
import {
  Box,
  Grid,
  Card,
  CardContent,
  Typography,
  Button,
  TextField,
  MenuItem,
  Select,
  FormControl,
  InputLabel,
  CircularProgress,
  Alert,
  List,
  ListItem,
  ListItemAvatar,
  Avatar,
  IconButton,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  Paper,
  InputAdornment,
  Tooltip,
  Chip,
  Stack,
  InputBase,
  Checkbox,
  FormControlLabel,
  FormHelperText,
  ListItemText,
  OutlinedInput,
} from "@mui/material"
import { ToggleButton, ToggleButtonGroup } from "@mui/material"
import "../styles/notifications.css"
import {
  Notifications as NotificationsIcon,
  Send,
  Person,
  Delete,
  Add,
  Schedule,
  PersonSearch,
  Title,
  Search as SearchIcon,
  LockOutlined,
  FormatBold,
  FormatItalic,
  FormatUnderlined,
  FormatListBulleted,
  Close,
  Groups,
} from "@mui/icons-material"
import { getUtilisateurs } from "../api/utilisateurs"
import { getNotifications, createNotification, deleteNotification } from "../api/notifications"

// Fonction pour formater la date de manière lisible
const formatReadableDateTime = (isoString) => {
  if (!isoString) return "Date invalide"
  try {
    return new Date(isoString).toLocaleString("fr-FR", {
      day: "2-digit",
      month: "2-digit", 
      year: "numeric",
      hour: "2-digit",
      minute: "2-digit",
    })
  } catch (e) {
    console.error("Erreur de formatage de date:", e)
    return "Date invalide"
  }
}

// Limite de caractères pour le titre
const MAX_TITRE_LENGTH = 100

const NotificationsDashboard = () => {
  const [loading, setLoading] = useState(false)
  const [formLoading, setFormLoading] = useState(false)
  const [utilisateurs, setUtilisateurs] = useState([])
  const [notifications, setNotifications] = useState([])
  const [error, setError] = useState("")
  const [success, setSuccess] = useState("")
  const [openDialog, setOpenDialog] = useState(false)
  const [searchQuery, setSearchQuery] = useState("")
  const [deleteConfirmId, setDeleteConfirmId] = useState(null)
  const [messageFormat, setMessageFormat] = useState(() => [])

  // État initial du formulaire
  const initialFormData = {
    titre: "",
    message: "",
    destinataires: [],
    secure: false,
  }
  const [formData, setFormData] = useState(initialFormData)

  useEffect(() => {
    loadData()
  }, [])

  // Fermer automatiquement les messages succès/erreur après 5 secondes
  useEffect(() => {
    let timer
    if (success || error) {
      timer = setTimeout(() => {
        setSuccess("")
        setError("")
      }, 5000)
    }
    return () => clearTimeout(timer)
  }, [success, error])

  const loadData = async () => {
    setLoading(true)
    setError("")
    try {
      const [utilisateursData, notificationsData] = await Promise.all([
        getUtilisateurs().then((res) => res.data || res),
        getNotifications().then((res) => res.data || res),
      ])

      setUtilisateurs(Array.isArray(utilisateursData) ? utilisateursData : [])
      const sortedNotifications = Array.isArray(notificationsData)
        ? notificationsData.sort((a, b) => new Date(b.date_envoi) - new Date(a.date_envoi))
        : []
      setNotifications(sortedNotifications)
    } catch (err) {
      console.error("Erreur lors du chargement des données:", err)
      setError("Erreur lors du chargement des données. Veuillez réessayer.")
      setUtilisateurs([])
      setNotifications([])
    } finally {
      setLoading(false)
    }
  }

  // Gestion des changements dans les inputs du formulaire
  const handleInputChange = (e) => {
    const { name, value, type, checked } = e.target

    // Gérer la limite de caractères pour le titre
    if (name === "titre" && value.length > MAX_TITRE_LENGTH) {
      return
    }

    setFormData((prev) => ({
      ...prev,
      [name]: type === "checkbox" ? checked : value,
    }))
  }

  // Gestion spécifique pour la sélection multiple des destinataires
  const handleDestinatairesChange = (event) => {
    const {
      target: { value },
    } = event
    setFormData((prev) => ({
      ...prev,
      destinataires: typeof value === 'string' ? value.split(',') : value,
    }))
  }

  // Gestion des boutons de formatage
  const handleFormat = (event, newFormats) => {
    setMessageFormat(newFormats);
  };

  // Fonction pour appliquer le formatage au texte sélectionné
  const applyFormatting = (format) => {
    const textarea = document.getElementById('message-input');
    if (!textarea) return;

    const start = textarea.selectionStart;
    const end = textarea.selectionEnd;
    const selectedText = formData.message.substring(start, end);
    
    if (selectedText) {
      let formattedText = selectedText;
      let beforeTag = '';
      let afterTag = '';
      
      // Définir les balises selon le format
      switch(format) {
        case 'bold':
          beforeTag = '**';
          afterTag = '**';
          break;
        case 'italic':
          beforeTag = '*';
          afterTag = '*';
          break;
        case 'underlined':
          beforeTag = '__';
          afterTag = '__';
          break;
        case 'list':
          formattedText = selectedText.split('\n').map(line => '- ' + line).join('\n');
          beforeTag = '';
          afterTag = '';
          break;
      }
      
      // Construire le nouveau texte
      const newText = formData.message.substring(0, start) + 
                      beforeTag + formattedText + afterTag + 
                      formData.message.substring(end);
      
      // Mettre à jour le state
      setFormData(prev => ({
        ...prev,
        message: newText
      }));
      
      // Repositionner le curseur
      setTimeout(() => {
        textarea.selectionStart = start + beforeTag.length;
        textarea.selectionEnd = start + beforeTag.length + formattedText.length;
        textarea.focus();
      }, 0);
    }
  };

  // Soumission du formulaire
  const handleSubmit = async (e) => {
    e.preventDefault()
    setFormLoading(true)
    setError("")
    setSuccess("")

    // Validation
    if (!formData.titre || !formData.message || formData.destinataires.length === 0) {
      setError("Tous les champs sont obligatoires.")
      setFormLoading(false)
      return
    }

    try {
      // Créer une notification pour chaque destinataire sélectionné
      const notifications = formData.destinataires.map(destinataireId => ({
        titre: formData.titre,
        message: formData.message,
        destinataire: destinataireId,
        date_envoi: new Date().toISOString(),
        secure: formData.secure,
      }))

      // Envoyer toutes les notifications
      const promises = notifications.map(notification => createNotification(notification))
      await Promise.all(promises)
      setSuccess(`${notifications.length} notification(s) envoyée(s) avec succès !`)

      await loadData()
      setOpenDialog(false)
      resetForm()
    } catch (err) {
      console.error("Erreur lors de l'enregistrement:", err)
      const apiErrorMessage = err.response?.data?.message || err.message
      setError(apiErrorMessage || "Erreur lors de l'envoi des notifications.")
    } finally {
      setFormLoading(false)
    }
  }

  // Demander confirmation avant suppression
  const confirmDelete = (id) => {
    setDeleteConfirmId(id)
  }

  // Annuler la suppression
  const cancelDelete = () => {
    setDeleteConfirmId(null)
  }

  // Supprimer la notification
  const handleDelete = async (id) => {
    setLoading(true)
    setError("")
    setSuccess("")
    try {
      await deleteNotification(id)
      setSuccess("Notification supprimée avec succès.")
      setNotifications((prev) => prev.filter((n) => n._id !== id))
      setDeleteConfirmId(null)
    } catch (err) {
      console.error("Erreur lors de la suppression:", err)
      setError("Erreur lors de la suppression.")
    } finally {
      setLoading(false)
    }
  }

  // Réinitialiser le formulaire
  const resetForm = () => {
    setFormData(initialFormData)
    setMessageFormat([])
    setError("")
    setFormLoading(false)
  }

  // Fermer le dialogue
  const handleCloseDialog = () => {
    resetForm()
    setOpenDialog(false)
  }

  // Obtenir le nom du destinataire
  const getUtilisateurInfo = (id) => {
    const utilisateur = utilisateurs.find((u) => u._id === id)
    return utilisateur ? `${utilisateur.nom} ${utilisateur.prenom}` : "Inconnu"
  }

  // Filtrage des notifications pour la recherche
  const filteredNotifications = useMemo(() => {
    if (!searchQuery) {
      return notifications
    }
    const lowerCaseQuery = searchQuery.toLowerCase()
    return notifications.filter((notification) => {
      const destinataireInfo = getUtilisateurInfo(notification.destinataire).toLowerCase()
      return (
        notification.titre.toLowerCase().includes(lowerCaseQuery) ||
        notification.message.toLowerCase().includes(lowerCaseQuery) ||
        destinataireInfo.includes(lowerCaseQuery)
      )
    })
  }, [notifications, searchQuery, utilisateurs])

  // Calcul des caractères restants pour le titre
  const titreCharsLeft = MAX_TITRE_LENGTH - formData.titre.length

  // Affichage pendant le chargement initial
  if (loading && notifications.length === 0) {
    return (
      <Box className="loading-container">
        <CircularProgress className="loading-spinner" />
        <Typography>Chargement des notifications...</Typography>
      </Box>
    )
  }

  return (
    <Box className="notifications-container">
      <Paper elevation={3} className="notifications-paper">
        {/* En-tête */}
        <Box className="notifications-header">
          <Typography variant="h4" component="h1" className="notifications-title">
            <NotificationsIcon fontSize="large" /> Gestion des Notifications
          </Typography>
          <Button
            variant="contained"
            className="btn-primary add-button"
            startIcon={<Add />}
            onClick={() => {
              resetForm()
              setOpenDialog(true)
            }}
          >
            Nouvelle Notification
          </Button>
        </Box>

        {/* Alertes */}
        {success && (
          <Alert severity="success" className="alert alert-success" onClose={() => setSuccess("")} sx={{ mb: 2 }}>
            {success}
          </Alert>
        )}
        {error && !openDialog && (
          <Alert severity="error" className="alert alert-error" onClose={() => setError("")} sx={{ mb: 2 }}>
            {error}
          </Alert>
        )}

        {/* Barre de recherche */}
        <Box className="filter-container">
          <Paper component="form" onSubmit={(e) => e.preventDefault()} className="search-container">
            <InputBase
              placeholder="Rechercher par titre, message ou destinataire..."
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              className="search-input"
              startAdornment={
                <InputAdornment position="start">
                  <SearchIcon className="search-icon" />
                </InputAdornment>
              }
            />
          </Paper>
        </Box>

        {/* Liste des notifications */}
        <Grid container spacing={3}>
          <Grid item xs={12}>
            <Card elevation={0} sx={{ border: "1px solid var(--gray-300)" }}>
              <CardContent sx={{ padding: 0 }}>
                <Typography variant="h6" sx={{ padding: "1rem 1.5rem", borderBottom: "1px solid var(--gray-300)" }}>
                  Historique des Notifications
                </Typography>

                {loading && notifications.length > 0 && (
                  <Box sx={{ p: 2, display: "flex", justifyContent: "center" }}>
                    <CircularProgress size={24} /> <Typography sx={{ ml: 1 }}>Chargement...</Typography>
                  </Box>
                )}

                {!loading && filteredNotifications.length === 0 ? (
                  <Box className="empty-state">
                    <NotificationsIcon className="empty-state-icon" />
                    <Typography className="empty-state-text">
                      {searchQuery ? "Aucune notification trouvée." : "Aucune notification à afficher."}
                    </Typography>
                    {!searchQuery && (
                      <Button
                        variant="contained"
                        className="btn-primary"
                        startIcon={<Add />}
                        onClick={() => {
                          resetForm()
                          setOpenDialog(true)
                        }}
                        sx={{ mt: 2 }}
                      >
                        Créer une notification
                      </Button>
                    )}
                  </Box>
                ) : (
                  <List className="notifications-list" disablePadding>
                    {filteredNotifications.map((notification) => (
                      <ListItem key={notification._id} className="notification-item" divider>
                        <Box className="notification-content">
                          <ListItemAvatar>
                            <Avatar className="notification-avatar">
                              {notification.secure ? <LockOutlined fontSize="small" /> : <NotificationsIcon />}
                            </Avatar>
                          </ListItemAvatar>

                          <Box className="notification-details">
                            <Typography variant="subtitle1" className="notification-title">
                              {notification.titre}
                            </Typography>
                            <Typography variant="body2" className="notification-message">
                              {notification.message}
                            </Typography>
                            <Stack direction="row" spacing={1} className="notification-meta">
                              <Tooltip title="Destinataire">
                                <Chip
                                  icon={<Person />}
                                  label={getUtilisateurInfo(notification.destinataire)}
                                  size="small"
                                  className="chip chip-user"
                                />
                              </Tooltip>
                              <Tooltip title="Date d'envoi">
                                <Chip
                                  icon={<Schedule />}
                                  label={formatReadableDateTime(notification.date_envoi)}
                                  size="small"
                                  className="chip chip-past"
                                />
                              </Tooltip>
                            </Stack>
                          </Box>

                          <Box className="notification-actions">
                            {deleteConfirmId === notification._id ? (
                              <Box className="delete-confirm">
                                <Tooltip title="Confirmer">
                                  <Button
                                    size="small"
                                    className="confirm-yes"
                                    onClick={() => handleDelete(notification._id)}
                                    disabled={loading}
                                  >
                                    Oui
                                  </Button>
                                </Tooltip>
                                <Tooltip title="Annuler">
                                  <Button size="small" className="confirm-no" onClick={cancelDelete} disabled={loading}>
                                    Non
                                  </Button>
                                </Tooltip>
                              </Box>
                            ) : (
                              <Tooltip title="Supprimer">
                                <IconButton
                                  className="icon-button icon-button-delete"
                                  onClick={() => confirmDelete(notification._id)}
                                  size="small"
                                  disabled={loading}
                                >
                                  <Delete fontSize="small" />
                                </IconButton>
                              </Tooltip>
                            )}
                          </Box>
                        </Box>
                      </ListItem>
                    ))}
                  </List>
                )}
              </CardContent>
            </Card>
          </Grid>
        </Grid>

        {/* Dialog de création */}
        <Dialog
          open={openDialog}
          onClose={handleCloseDialog}
          maxWidth="sm"
          fullWidth
          className="modal modal-v2"
          scroll="paper"
        >
          <DialogTitle className="modal-header modal-header-v2">
            <NotificationsIcon className="header-icon" />
            <Box>
              <Typography variant="h6" component="div">
                Nouvelle Notification
              </Typography>
              <Typography variant="body2" className="header-subtitle">
                Créez et envoyez vos notifications instantanément
              </Typography>
            </Box>
          </DialogTitle>

          <form onSubmit={handleSubmit}>
            <DialogContent className="modal-content modal-content-v2" style={{ maxHeight: "60vh", overflowY: "auto" }}>
              {error && (
                <Alert severity="error" className="alert alert-error" sx={{ mb: 2 }}>
                  {error}
                </Alert>
              )}

              <Grid container spacing={3}>
                {/* Titre */}
                <Grid item xs={12} className="form-group form-group-v2">
                  <InputLabel htmlFor="titre-input" className="form-label-v2">
                    Titre de la notification
                  </InputLabel>
                  <FormControl fullWidth>
                    <TextField
                      id="titre-input"
                      name="titre"
                      placeholder="Ex: Maintenance programmée"
                      value={formData.titre}
                      onChange={handleInputChange}
                      required
                      className="form-control form-control-v2"
                      inputProps={{ maxLength: MAX_TITRE_LENGTH }}
                      InputProps={{
                        startAdornment: (
                          <InputAdornment position="start">
                            <Title className="input-icon" />
                          </InputAdornment>
                        ),
                      }}
                    />
                    <FormHelperText className="char-counter">{titreCharsLeft} caractères restants</FormHelperText>
                  </FormControl>
                </Grid>

                {/* Message */}
                <Grid item xs={12} className="form-group form-group-v2">
                  <InputLabel htmlFor="message-input" className="form-label-v2">
                    Message
                  </InputLabel>
                  <Box className="message-toolbar">
                    <ToggleButtonGroup
                      value={messageFormat}
                      onChange={handleFormat}
                      aria-label="text formatting"
                      size="small"
                    >
                      <ToggleButton 
                        value="bold" 
                        aria-label="bold"
                        onClick={() => applyFormatting('bold')}
                      >
                        <FormatBold />
                      </ToggleButton>
                      <ToggleButton 
                        value="italic" 
                        aria-label="italic"
                        onClick={() => applyFormatting('italic')}
                      >
                        <FormatItalic />
                      </ToggleButton>
                      <ToggleButton 
                        value="underlined" 
                        aria-label="underline"
                        onClick={() => applyFormatting('underlined')}
                      >
                        <FormatUnderlined />
                      </ToggleButton>
                      <ToggleButton 
                        value="list" 
                        aria-label="list"
                        onClick={() => applyFormatting('list')}
                      >
                        <FormatListBulleted />
                      </ToggleButton>
                    </ToggleButtonGroup>
                  </Box>
                  <FormControl fullWidth>
                    <TextField
                      id="message-input"
                      name="message"
                      placeholder="Rédigez votre message ici..."
                      multiline
                      rows={4}
                      value={formData.message}
                      onChange={handleInputChange}
                      required
                      className="form-control form-control-v2 form-control-textarea"
                    />
                  </FormControl>
                </Grid>

                {/* Destinataires */}
                <Grid item xs={12} className="form-group form-group-v2">
                  <InputLabel htmlFor="destinataires-select" className="form-label-v2">
                    Destinataires
                  </InputLabel>
                  <FormControl fullWidth>
                    <Select
                      labelId="destinataires-label-hidden"
                      id="destinataires-select"
                      multiple
                      value={formData.destinataires}
                      onChange={handleDestinatairesChange}
                      input={<OutlinedInput />}
                      renderValue={(selected) => (
                        <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.5 }}>
                          {selected.map((value) => (
                            <Chip
                              key={value}
                              label={getUtilisateurInfo(value)}
                              size="small"
                              className="chip chip-user"
                            />
                          ))}
                        </Box>
                      )}
                      className="form-control form-control-v2"
                      displayEmpty
                      MenuProps={{
                        PaperProps: {
                          style: {
                            maxHeight: 48 * 4.5 + 8,
                            width: 250,
                          },
                        },
                      }}
                      startAdornment={
                        <InputAdornment position="start" sx={{ ml: 1.5, mr: -0.5, color: "var(--gray-500)" }}>
                          <Groups />
                        </InputAdornment>
                      }
                    >
                      <MenuItem value="" disabled>
                        <em className="select-placeholder">Sélectionnez les destinataires</em>
                      </MenuItem>
                      {utilisateurs.map((user) => (
                        <MenuItem key={user._id} value={user._id}>
                          <Checkbox checked={formData.destinataires.indexOf(user._id) > -1} />
                          <ListItemText 
                            primary={`${user.nom} ${user.prenom}`}
                            secondary={user.email}
                          />
                        </MenuItem>
                      ))}
                    </Select>
                    {formData.destinataires.length > 0 && (
                      <FormHelperText>
                        {formData.destinataires.length} destinataire(s) sélectionné(s)
                      </FormHelperText>
                    )}
                  </FormControl>
                </Grid>

                {/* Info envoi immédiat */}
                <Grid item xs={12}>
                  <Alert severity="info" icon={<Schedule />}>
                    La notification sera envoyée immédiatement après validation.
                  </Alert>
                </Grid>

                {/* Notification sécurisée */}
                <Grid item xs={12} className="form-group-v2 checkbox-group">
                  <FormControlLabel
                    control={
                      <Checkbox
                        name="secure"
                        checked={formData.secure}
                        onChange={handleInputChange}
                        icon={<LockOutlined sx={{ color: "var(--gray-400)" }} />}
                        checkedIcon={<LockOutlined sx={{ color: "var(--primary-color)" }} />}
                        className="custom-checkbox"
                      />
                    }
                    label="Notification sécurisée"
                    className="form-label-v2"
                  />
                </Grid>
              </Grid>
            </DialogContent>

            <DialogActions className="modal-footer modal-footer-v2">
              <Button
                onClick={handleCloseDialog}
                className="btn-secondary btn-secondary-v2"
                disabled={formLoading}
                startIcon={<Close />}
              >
                Annuler
              </Button>
              <Button
                type="submit"
                variant="contained"
                disabled={formLoading}
                className="btn-primary btn-primary-v2"
                startIcon={formLoading ? <CircularProgress size={20} color="inherit" /> : <Send />}
              >
                {formLoading ? "Envoi..." : "Envoyer"}
              </Button>
            </DialogActions>
          </form>
        </Dialog>
      </Paper>
    </Box>
  )
}

export default NotificationsDashboard