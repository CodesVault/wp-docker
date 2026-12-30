# WP Docker
Zero configuration tool for setting up Docker environment for WordPress development.

<br>
<p>
WP Docker is a CLI tool that create LAMP stack for WordPress development using Docker and Docker Compose.
<br>
Each development Environment will run into Docker containers and completely isolated.
</p>

<br>
<p>
<strong>Features:</strong>
	<li>One command, Zero configuration Docker environment setup</li>
	<li>Can access into Docker container using <code>docker-compose exec php bash</code>. Installing composer packages.</li>
	<li>Choose any PHP FPM version that is available in <a href="https://hub.docker.com/_/php">Docker Hub</a></li>
	<li>Choose any NODEJS version. Build assets isolatly in the container.</li>
	<li>Choose any WordPress release version from <a href="https://wordpress.org/download/releases/">Here</a></li>
	<li>Nginx</li>
	<li>Mysql</li>
	<li>PHPMyAdmin</li>
	<li>WP CLI</li>
	<li>Xdebug</li>
</p>

<br>
<br>

## Prerequisites
On Linux and macOS, install Docker, Docker Compose and CURL. The `docker` and `docker-compose` commands should run without root permissions.

## Windows

Start Docker Desktop in Linux containers mode. Use PowerShell 5.1 or later and a recent Docker Compose plugin with support for [!override](https://docs.docker.com/reference/compose-file/merge/#replace-value). You can check the installed version with `docker compose version`.

Clone this repository or extract its source ZIP. Keep `wp-docker.ps1` and `master_docker` together. Open PowerShell in the folder where you want to create your site and run the script by its full path.

```powershell
$wpDocker = 'C:\Tools\wp-docker\wp-docker.ps1'
& $wpDocker
```

Enter a new lowercase domain prefix (for example, `my-site`), choose PHP and Node.js versions, then answer **y** to download WordPress. If you skip the download, put your own WordPress files in `my-site\wordpress`. The script prints localhost URLs for WordPress and phpMyAdmin. Windows setup leaves the hosts file unchanged.

```powershell
Set-Location .\my-site
& $wpDocker --routes
```

Run `docker compose` from the generated folder so it also loads `docker-compose.override.yml`. The override binds ports to 127.0.0.1 and stores MySQL data in a Docker volume. If a port is already in use, change it in `.env` and retry `docker compose up -d --build`.

## Installation on Linux and macOS
* Download the `codesvault.zip` from [latest release](https://github.com/CodesVault/wp-docker/releases/tag/v1.1.0)
* Make `codesvault/wp-docker` file executable. Run: `sudo chmod +x codesvault/wp-docker`
* Add repo into your PATH.
	* If you're using ZSH then you can make an alias into `zshrc` file. `alias wp-docker="~/codesvault/wp-docker"`.
	* If you're using Bash then edit your `.bashrc` and add: `export PATH=~/codesvault/wp-docker:$PATH`

<br>
<br>

## Usage on Linux and macOS
Just go to your desired folder and run
``` bash
wp-docker
```

<br>

When the setup process is done change directory (cd) in to the domain prefix that you have been provided.
Here Docker configurations and WordPress is ready to use.
<br>
Incase if you forgate your domain or PHPMyAdmin url then just run `wp-docker --routes`.

<br>
<br>

## Contributors

| Name| Github username |
| ----------- | ----------- |
| AbmSourav      | [@AbmSourav](https://github.com/AbmSourav)   |
