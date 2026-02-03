module c3androiddemo;

import std::io;
import libc;
import android;
import egl;
import gl;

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

    EGLDisplay display;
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
    
    
    // Setup OpenGL
    const float[] VERTEXES = {
    	   0,  0.5,
    	 0.5, -0.5,
    	-0.5, -0.5
    };
    const float[] COLORS = {
    	1.0, 0.0, 1.0, 1.0,
    	0.0, 1.0, 0.0, 1.0,
    	0.0, 0.0, 1.0, 1.0,
    };
    
    const ZString VERTEX_SHADER = `
	attribute vec4 position;
	attribute vec4 color;
	varying vec4 vcolor;
	void main()
	{
		gl_Position = vec4(position.xyz, 1.0);
		vcolor = color;
	}`;

	const ZString FRAGMENT_SHADER = `
	precision mediump float;
	varying vec4 vcolor;
	void main()
	{
	gl_FragColor = vec4 (vcolor.xyz, 1.0);
	}`;
	
	uint vertex = gl::createShader(gl::VERTEX_SHADER);
	gl::shaderSource(vertex, 1, &VERTEX_SHADER, null);
	gl::compileShader(vertex);
	
	uint fragment = gl::createShader(gl::FRAGMENT_SHADER);
	gl::shaderSource(fragment, 1, &FRAGMENT_SHADER, null);
	gl::compileShader(fragment);
	
	// Combine shaders into program
	uint program = gl::createProgram();
	gl::attachShader(program, vertex);
	gl::attachShader(program, fragment);
	gl::linkProgram(program);
	// Use it
	gl::useProgram(program);
	
	// Point position attribute to vertexes
	int position = gl::getAttribLocation(program, "position");
	gl::enableVertexAttribArray(position);
	gl::vertexAttribPointer(position, 2, gl::FLOAT, gl::FALSE, 0, VERTEXES);
	// Point color attribute to colors
	int color = gl::getAttribLocation(program, "color");
	gl::enableVertexAttribArray(color);
	gl::vertexAttribPointer(color, 4, gl::FLOAT, gl::FALSE, 0, COLORS);
    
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
    
    // Setup OpenGL
}

fn void Engine.draw(self)
{
	gl::clearColor(0.5, 0.7, 0.85, 1);
    gl::clear(gl::COLOR_BUFFER_BIT);
    
    gl::drawArrays(gl::TRIANGLES, 0, 3);
    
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
	
	// Load EGL
	void* eglHandler = libc::dlopen("/system/lib64/libEGL.so", libc::RTLD_LAZY);
	egl::getProcAddress = libc::dlsym(eglHandler, "eglGetProcAddress");
	libc::dlclose(eglHandler);
	if (!egl::loadSymbols(fn void*(char* name) => egl::getProcAddress(name))) return;
	if (!gl::loadSymbols(egl::getProcAddress)) return;
	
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