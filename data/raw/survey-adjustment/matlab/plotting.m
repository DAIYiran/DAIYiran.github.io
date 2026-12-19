%EXAMPLE SCRIPT FOR PLOTTING OF A NETWORK
clear
close

%Defining x- and y-coordinates of network points and putting them into two
%vectors: one vector with all x-coordinates and one with all y-coordinates.
x = [10 18 19 15];
y = [12 10 20 30];

%Plotting point 1. The plot command requires three arguments within
%parentheses: 1) the x-coordinate of the point to be plotted, 2) the
%y-coordinate of the point to be plotted, and 3) the specifications of the
%marker (between single quotation marks). The first symbol in 3) is the
%form of the marker (in this case 'o' for a circle), and the second is the
%colour of the marker (in this case 'k' for black). More options can be
%found in the help section under 'LineSpec'.
plot (x(1),y(1),'ok')

%Setting the range of the x- and y-axes of the plot. Note that the minimum 
%and maximum values of the x- and y-axes have here been set based on the 
%coordinates of the points to be plotted.
xlim([min(x)-1 max(x)+1])
ylim([min(y)-1 max(y)+1])

%Making sure that the x- and y-axes of the points are equal in scale to
%prevent distortion of the plot.
axis equal

%Holding on the plot so additional points and lines can be added on top.
hold on

%Plotting the other points. Several points can be plotted at once by using
%a vector of x-coordinates and a vector of y-coordinates as input. This
%command plots black triangles (indicated by ^). In addition, a colour for
%the interior of the triangles is selected (red).
plot (x(2:4),y(2:4),'^k','markerfacecolor','r')

%Plotting a line from point 1 via 2 to 3. The '-'-symbol indicates that
%a solid line is drawn, the colour of which is green ('g').
plot (x(1:3),y(1:3),'-g')

%Plotting black dashed lines from point 3 to all other points. Note that 
%here the x- and y-coordinates have been arranged in 2x3 arrays, where
%the top row contains the coordinates of the 'from'-stations and the 
%bottom row contains the coordinates of the 'to'-stations.
plot ([x(3) x(3) x(3); x(1) x(2) x(4)],[y(3) y(3) y(3); y(1) y(2) y(4)],'--k')

%Plotting station numbers next to the points. Text can be entered using the
%'text' command. Note the small addition to the x-coordinates to make sure
%the point numbers are printed just to the right of the actual points.
text(x+0.5,y,['1'; '2'; '3'; '4'])

%Error ellipses can be plotted using the ellipse.m function also available
%on Blackboard. This function must be copied into the same directory as the
%program you're running. The ellipse function requires at least 5
%arguments: 1) the semi-major axis of the ellipse, 2) the semi-minor axis
%of the ellipse, 3) the orientation of the ellipse (in radians), 4) the 
%x-coordinate of the centre position of the ellipse, and 5) the 
%y-coordinate of the centre position of the ellipse. Additional arguments
%can be added; see the ellipse.m file for details.

%Defining the ellipse axes.
a = 0.002;
b = 0.001;
theta = -pi/4; %-45 degrees

%Magnifying the ellipse axes by a factor 1000 to make them visible.
magnif = 1000;
a_mag = a*magnif;
b_mag = b*magnif;

%Plotting a blue ellipse of the above size and orientation at point 3. 
%Multiple ellipses can also be plotted at once if the function arguments 
%(a_mag, b_mag, theta, etc.) are vectors.
ellipse(a_mag,b_mag,theta,x(3),y(3),'b')

%Plotting the scale of the ellipse. The 'errorbar' command can be used for
%this, which requires three arguments: 1) the x-coordinate of the errorbar,
%2) the y-coordinate of the errorbar, 3) the length of the errorbar. The
%fourth argument added here specifies the colour.
errorbar(22,14,1,'m')

%Indicating the size of the errorbar.
text(22.5,14,'2 mm')

%Upon running this script, a Matlab figure will pop up. The figure can be
%edited in many ways. For example, Edit > Axes Properties... can be used to
%enter a title, enter axis labels, show grid lines, edit tickmarks, etc.
%The figure can be saved in many different image formats. Saving it in .fig
%format allows you to reopen and edit the figure at a later time.

%End example
