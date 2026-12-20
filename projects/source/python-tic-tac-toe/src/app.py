try:
    from di.container import Container
    from web.route.game_controller import create_app
except ImportError:
    from .di.container import Container
    from .web.route.game_controller import create_app


container = Container()
app = create_app(container.service)


if __name__ == "__main__":
    app.run(debug=False)
