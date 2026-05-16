# TechSprint Infrastructure

## Deployment

```bash
./deploy.sh users.csv azure       # samo Azure
./deploy.sh users.csv openstack   # samo OpenStack
./deploy.sh users.csv all         # oboje
```

## Credentials

### Azure
Password: `TechSprint2026!Az`

```bash
ssh azureuser@20.43.63.69          # jumphost (public IP)
ssh azureuser@10.0.0.5             # lead
ssh azureuser@10.1.0.5             # lukalukic moodle
ssh azureuser@10.2.0.4             # markomarkic moodle
```

### OpenStack
Admin password: `TechSprint2026!`

```bash
ssh rocky@<floating-ip>            # jumphost
ssh rocky@10.0.0.5                 # lead
ssh rocky@10.1.0.5                 # lukalukic moodle
ssh rocky@10.2.0.5                 # markomarkic moodle
```

| Korisnik | Lozinka | Projekt |
|---|---|---|
| luka.lukic | DevPass2026! | project-techsprint-dev-lukalukic |
| marko.markic | DevPass2026! | project-techsprint-dev-markomarkic |
| ana.anic | LeadPass2026! | project-techsprint-lead |
