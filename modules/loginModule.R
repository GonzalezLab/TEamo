######-
#### Login Module ----
######-

#' Login Page UI
#'
#' Displays a centered login form with username and password fields.
#'
#' @param id character. Shiny module id.
#'
#' @return UI elements for the login page.
loginUI <- function(id) {
  ns <- NS(id)

  tagList(
    tags$script(HTML(sprintf("
      $(document).on('keydown', '#%s, #%s', function(e) {
        if (e.key === 'Enter') {
          e.preventDefault();
          document.getElementById('%s').click();
        }
      });
    ", ns("username"), ns("password"), ns("login")))),
    tags$style(HTML("
      #loginOverlay {
        background-color: #f4f4f4;
        display: flex;
        align-items: center;
        justify-content: center;
      }
      .login-box {
        max-width: 380px;
        width: 100%;
        background: #fff;
        border-radius: 8px;
        padding: 32px 36px 24px 36px;
        box-shadow: 0 2px 16px rgba(0,0,0,0.13);
      }
      .login-box h2 {
        margin-top: 0;
        margin-bottom: 24px;
        text-align: center;
        color: #333;
      }
      .login-box .btn-login {
        width: 100%;
        margin-top: 8px;
      }
      .login-error {
        color: #c0392b;
        margin-top: 10px;
        font-size: 14px;
        text-align: center;
        min-height: 20px;
      }
      .login-logo {
        text-align: center;
        margin-bottom: 10px;
        font-size: 2.2em;
        color: #e6a817;
      }
    ")),
    div(
      class = "login-box",
      div(class = "login-logo", icon("yammer", lib = "font-awesome")),
      h2("TEammo"),
      textInput(ns("username"), "Username", placeholder = "Enter username"),
      passwordInput(ns("password"), "Password", placeholder = "Enter password"),
      actionButton(
        ns("login"), "Login",
        class = "btn btn-primary btn-login"
      ),
      div(
        class = "login-error",
        textOutput(ns("loginError"))
      )
    )
  )
}

#' Login Server Module
#'
#' Validates username and password against a TSV credentials file.
#' Passwords in the TSV must be stored as SHA-256 hashes (hex string,
#' computed with \code{digest::digest(password, algo = "sha256", serialize = FALSE)}).
#'
#' @param id character. Shiny module id.
#' @param credentials_file character. Path to the TSV file containing credentials.
#'   The file must have a header row with columns \code{username} and \code{password}.
#'   Defaults to \code{"credentials.tsv"} in the working directory.
#'
#' @return A \code{reactiveVal} that is \code{TRUE} after a successful login,
#'   \code{FALSE} otherwise.
loginServer <- function(id, credentials_file = "credentials.tsv", authenticated) {
  moduleServer(id, function(input, output, session) {

    observeEvent(input$login, {
      req(input$username, input$password)

      creds <- tryCatch(
        read.table(
          credentials_file,
          sep         = "\t",
          header      = TRUE,
          stringsAsFactors = FALSE,
          quote       = ""
        ),
        error = function(e) NULL
      )

      if (is.null(creds) || !all(c("username", "password") %in% names(creds))) {
        output$loginError <- renderText("Login service unavailable. Please contact the administrator.")
        return()
      }

      hashed_input <- digest::digest(input$password, algo = "sha256", serialize = FALSE)

      valid <- any(
        trimws(creds$username) == trimws(input$username) &
        trimws(creds$password) == hashed_input
      )

      if (valid) {
        showNotification("Welcome to the best TE curation app", type = "warning", duration = 3)
        session$sendCustomMessage("setAuthCookie", list())
        authenticated(TRUE)
      } else {
        output$loginError <- renderText("Invalid username or password.")
      }
    })

    return(authenticated)
  })
}
