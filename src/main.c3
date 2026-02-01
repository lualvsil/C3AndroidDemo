module c3androiddemo;

import std::io;
import android;
import egl;

const uint GL_COLOR_BUFFER_BIT = 0x4000;
extern fn void glClearColor(float, float, float, float);
extern fn void glClear(uint);

struct Engine
{
	AndroidApp* app;
	EGLDisplay display;
	EGLSurface surface;
	EGLContext context;
	
	bool animating;
}

fn int Engine.init_display(&self)
{
    EGLint[] attribs =
    {
        egl::SURFACE_TYPE, egl::WINDOW_BIT,
        egl::RENDERABLE_TYPE, egl::OPENGL_ES2_BIT,
        egl::BLUE_SIZE, 8,
        egl::GREEN_SIZE, 8,
        egl::RED_SIZE, 8,
        egl::NONE,
    };

    EGLDisplay display;;
    if ((display = egl::getDisplay(egl::DEFAULT_DISPLAY)) == egl::NO_DISPLAY)
    {
        return -1;
    }

    if (!egl::initialize(display, null, null))
    {
        return -1;
    }

    EGLConfig config;
    EGLint numConfigs;
    if (!egl::chooseConfig(display, attribs, &config, 1, &numConfigs))
    {
        return -1;
    }

    EGLint format;
    if (!egl::getConfigAttrib(display, config, egl::NATIVE_VISUAL_ID, &format))
    {
        return -1;
    }
    
    self.app.window.setBuffersGeometry(0, 0, format);

    EGLSurface surface;
    if (!(surface = egl::createWindowSurface(display, config, (EGLNativeWindowType) self.app.window, null)))
    {
        return -1;
    }

    EGLint[] ctx_attrib = { egl::CONTEXT_CLIENT_VERSION, 2, egl::NONE };
    EGLContext context;
    if (!(context = egl::createContext(display, config, null, ctx_attrib)))
    {
        return -1;
    }

    if (egl::makeCurrent(display, surface, surface, context) == egl::FALSE)
    {
        return -1;
    }
    
    self.display = display;
    self.surface = surface;
    self.context = context;
    
    self.animating = true;
    
    return 0;
}

fn void Engine.term_display(&self)
{
	if (self.display != egl::NO_DISPLAY)
	{
	    egl::makeCurrent(self.display, egl::NO_SURFACE, egl::NO_SURFACE, egl::NO_CONTEXT);
        if (self.context != egl::NO_CONTEXT)
        {
            egl::destroyContext(self.display, self.context);
        }
        if (self.surface != egl::NO_SURFACE)
        {
            egl::destroySurface(self.display, self.surface);
        }
        egl::terminate(self.display);
    }
    
    self.animating = false;
    self.display = egl::NO_DISPLAY;
    self.surface = egl::NO_SURFACE;
    self.context = egl::NO_CONTEXT;
}

fn void Engine.draw(self)
{
	glClearColor(1, 0, 0, 1);
    glClear(GL_COLOR_BUFFER_BIT);
    
    egl::swapBuffers(self.display, self.surface);
}

// Don't delete
fn void main() {}
fn void onAppCmd(AndroidApp* app, AppCmd cmd)
{
	Engine* engine = app.userData;
	
	switch (cmd)
	{
		case AppCmd.INIT_WINDOW:
			if (engine.init_display() == 0) {
				engine.draw();
			}
		case AppCmd.TERM_WINDOW:
			engine.term_display();
		default: break;
	}
}

fn void android_main(AndroidApp* app) @export("android_main")
{
	Engine engine;
	engine.app = app;
	
	app.userData = &engine;
	app.onAppCmd = &onAppCmd;
	
	while (1)
	{
		int ident;
		int events;
		AndroidPollSource* source;
		
		do
		{
			ident = android::alooper_pollOnce(engine.animating ? 0 : -1, &events, null, &source);
			
			if (source) {
				source.process(app, source);
			}
		} while (ident >= 0);
		if (app.destroyRequested != 0) break;
		
		if (engine.animating)
		{
			engine.draw();
		}
	}
}